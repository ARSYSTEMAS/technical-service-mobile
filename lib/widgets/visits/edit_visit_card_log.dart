import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/models/images_model.dart';
import 'package:tsmobile/models/part_request_model.dart';
import 'package:tsmobile/models/tickets_model.dart';
import 'package:tsmobile/models/visit_model.dart';
import 'package:tsmobile/providers/image_provider_visit.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/services/tabulator_service.dart';
import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:tsmobile/widgets/images_loaders/image_uploader_visits.dart';
import 'package:tsmobile/widgets/visits/request_part_visit.dart';

class EditVisitPage extends StatefulWidget {
  final Visit visit;
  final String type;
  final String ticketId;
 
  const EditVisitPage({
    super.key,
    required this.visit,
    required this.type,
    required this.ticketId,
  });

  @override
  _EditVisitPageState createState() => _EditVisitPageState();
}

class _EditVisitPageState extends State<EditVisitPage> {
  final TabulatorService _tabulatorService = TabulatorService();
  List<MultiSelectItem<String>> _items = [];
  List<String> _initialValues = [];
  final ValueNotifier<List<ImageData>> _imagesSendNotifier = ValueNotifier([]);
  final ValueNotifier<List<Repuesto>> _partRequestsNotifier = ValueNotifier([]);
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMoreData = true;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    // Set loading state before starting async operations
    _isLoading = true;

    // Load all data in parallel
    Future.wait([_loadTabulators(), _fetchImages(), _fetchPartRequests()])
        .then((_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }).catchError((error) {
      print('Error loading data: $error');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  Future<void> _loadTabulators() async {
    if (_isLoadingMore || !_hasMoreData) return;

    // Don't set _isLoading here as it's already set in initState
    setState(() {
      _isLoadingMore = true;
    });

    // Get the current ticket information from the TicketProvider
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    await ticketProvider.loadTicketById(widget.ticketId);

    // Use ticketInfo directly instead of searching in the tickets list
    final ServiceTicket? currentTicket = ticketProvider.ticketInfo;

    // Extract the SKU/item code from the service call details
    final String itemCode = currentTicket?.serviceCallDetail['itemCode'] ?? '';

    final tabulatorData = await _tabulatorService.fetchTabulators(
        page: _currentPage, ticketId: int.parse(widget.ticketId));
    if (tabulatorData != null && tabulatorData.containsKey('data')) {
      List<dynamic> data = tabulatorData['data'];
      if (!mounted) return;
      setState(() {
        // Filter the tabulator data to only include items matching the current ticket's SKU
        if (itemCode.isNotEmpty) {
          data = data.where((item) {
            // Check if the item's repuestos contains the current ticket's item code
            // This assumes that 'repuestos' field contains the SKU information
            return item['producto'] == itemCode;
          }).toList();
        }

        _items = _items
            .toSet()
            .union(data
                .map((item) =>
                    MultiSelectItem<String>(item['n'], item['repuestos']))
                .toSet())
            .toList();
        //
        _currentPage++;
        _isLoadingMore = false;
        _hasMoreData = data.isNotEmpty;

        // Initialize with previously selected services if they exist
        if (widget.visit.services.isNotEmpty) {
          _initialValues = List.from(widget.visit.services);
        }
      });
    } else {
      setState(() {
        _isLoadingMore = false;
        _hasMoreData = false;
      });
    }
  }

  Future<void> _fetchImages() async {
    try {
      final images = await _fetchImagesForVisit(widget.visit.id);
      _imagesSendNotifier.value = images;
    } catch (e) {
      print('Error fetching images: $e');
    }
  }

  Future<List<ImageData>> _fetchImagesForVisit(int visitId) async {
    // Implement your image fetching logic here
    return [];
  }

  Future<void> _fetchPartRequests() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse(
            '${dotenv.env['API_URL']}part-requests?technical_visit_id=${widget.visit.id}&page=1'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data.containsKey('data')) {
          final List<dynamic> partRequestsJson = data['data'];
          _partRequestsNotifier.value =
              partRequestsJson.map((json) => Repuesto.fromJson(json)).toList();
        }
      }
    } catch (e) {
      print('Error fetching part requests: $e');
    }
  }

  void _showServiceSelection() {
    // If still loading, show a loading indicator
    if (_isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Cargando servicios, por favor espere...')),
      );
      return;
    }

    // If items are empty after loading, show a message
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No hay servicios disponibles para este ticket')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ServiceSelectionBottomSheet(
        items: _items,
        initialValues: _initialValues,
        onServicesSelected: (services) {
          setState(() {
            _initialValues = services;
            widget.visit.selectedServicios = services;
          });
        },
      ),
    );
  }

  Future<void> _saveVisit() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final imageProvider =
          Provider.of<ImagesVisitProviderModel>(context, listen: false);
      List<File> imageFiles =
          imageProvider.newImagePaths.map((path) => File(path)).toList();

      // Use existing services if no new ones are selected
      final servicesToSave = widget.visit.selectedServicios.isNotEmpty
          ? widget.visit.selectedServicios
          : widget.visit.services;

      Map<String, dynamic> data = {
        'title': widget.visit.title,
        'visit_date': widget.visit.visitDate.toIso8601String(),
        'services': servicesToSave,
        'observations': widget.visit.observations,
        'tabulator_id': 50,
        'meta': {
          'services': servicesToSave,
          'spareparts': widget.visit.visitDate.toIso8601String(),
          'observations': widget.visit.observations,
        }
      };

      final serviceVisit = VisitService();
      print('Data: $data');
      print('Visit ID: ${widget.visit.id}');
      print('Image Files: $imageFiles');
      final success = await serviceVisit.sendUpdateDataVisit(
          data, widget.visit.id, imageFiles);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Visita guardada exitosamente')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar la visita')),
        );
      }
    } catch (e) {
      print('Error saving visit: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al guardar la visita')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.primary,
        title: Text(
          widget.type == 'Nuevo'
              ? 'Agregar Nueva Visita'
              : 'Bitácora - ${widget.visit.createdAt.toLocal().toString().split(' ')[0]}',
          style: AppStyle.txtPoppinsSemiBold18White,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              color: Theme.of(context).colorScheme.onPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic Information Section
            // Text(
            //   'Información Básica',
            //   style: theme.textTheme.titleLarge?.copyWith(
            //     color: theme.colorScheme.onBackground,
            //     fontWeight: FontWeight.w600,
            //   ),
            // ),
            // const SizedBox(height: 16),
            // _InfoRow(
            //   icon: Icons.title,
            //   label: 'Título',
            //   value: widget.visit.title,
            // ),
            // const SizedBox(height: 12),
            // _InfoRow(
            //   icon: Icons.calendar_today,
            //   label: 'Fecha de Visita',
            //   value: widget.visit.visitDate.toLocal().toString().split(' ')[0],
            // ),
            // const SizedBox(height: 24),

            // Services Section
            Text(
              'Servicios',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _showServiceSelection,
              icon: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.onPrimary),
                      ),
                    )
                  : const Icon(Icons.add),
              label: Text(
                _isLoading
                    ? 'Cargando servicios...'
                    : (_initialValues.isEmpty
                        ? 'Seleccionar Servicios'
                        : '${_initialValues.length} servicios seleccionados'),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Photos Section
            Text(
              'Fotos de la visita',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<List<ImageData>>(
              valueListenable: _imagesSendNotifier,
              builder: (context, imagesSend, child) {
                return ImageUploaderVisits(
                  initialImages: imagesSend,
                  showAddButton: true,
                );
              },
            ),
            const SizedBox(height: 24),

            // Request Parts Section
            Text(
              'Solicitud de Repuestos',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    tabs: const [
                      Tab(text: 'Nueva Solicitud'),
                      Tab(text: 'Historial'),
                    ],
                    labelColor: theme.colorScheme.primary,
                    unselectedLabelColor:
                        theme.colorScheme.onSurface.withOpacity(0.6),
                    indicatorColor: theme.colorScheme.primary,
                  ),
                  SizedBox(
                    height: 300, // Adjust height as needed
                    child: TabBarView(
                      children: [
                        // New Request Tab
                        RepuestoScreen(visit: widget.visit),
                        // History Tab
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: ValueListenableBuilder<List<Repuesto>>(
                            valueListenable: _partRequestsNotifier,
                            builder: (context, partRequests, child) {
                              if (partRequests.isEmpty) {
                                return Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.inventory_2_outlined,
                                        size: 64,
                                        color: theme.colorScheme.onSurface
                                            .withOpacity(0.3),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No hay solicitudes de repuesto',
                                        style:
                                            theme.textTheme.bodyLarge?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return ListView.builder(
                                itemCount: partRequests.length,
                                itemBuilder: (context, index) {
                                  final request = partRequests[index];
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ListTile(
                                      leading: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: _getChipColor(request.status)
                                              .withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          _getChipIcon(request.status),
                                          color: _getChipColor(request.status),
                                        ),
                                      ),
                                      title: Text(
                                        request.name ?? 'Repuesto Desconocido',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        request.observation,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                      ),
                                      trailing: Text(
                                        _getStatusLabel(request.status),
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: _getChipColor(request.status),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            Center(
              child: SizedBox(
                width: 300,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveVisit,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isLoading ? 'Guardando...' : 'Guardar'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getChipColor(int status) {
    switch (status) {
      case 1:
        return Colors.blue;
      case 2:
        return Colors.green;
      case 3:
        return Colors.red;
      case 4:
        return Colors.purple;
      case 5:
        return Colors.orange;
      case 6:
        return Colors.amber;
      case 7:
        return Colors.teal;
      case 8:
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  IconData _getChipIcon(int status) {
    switch (status) {
      case 1:
        return Icons.new_releases;
      case 2:
        return Icons.check_circle;
      case 3:
        return Icons.cancel;
      case 4:
        return Icons.local_shipping;
      case 5:
        return Icons.shopping_cart;
      case 6:
        return Icons.attach_money;
      case 7:
        return Icons.approval;
      case 8:
        return Icons.shopping_bag;
      default:
        return Icons.help;
    }
  }

  String _getStatusLabel(int status) {
    switch (status) {
      case 1:
        return 'Nueva solicitud';
      case 2:
        return 'Repuesto aprobado';
      case 3:
        return 'Repuesto rechazado';
      case 4:
        return 'Entregado';
      case 5:
        return 'Compra requerida';
      case 6:
        return 'Presupuesto nuevo';
      case 7:
        return 'Presupuesto aprobado';
      case 8:
        return 'Repuesto comprado';
      default:
        return 'Desconocido';
    }
  }
}

class _ServiceSelectionBottomSheet extends StatefulWidget {
  final List<MultiSelectItem<String>> items;
  final List<String> initialValues;
  final Function(List<String>) onServicesSelected;

  const _ServiceSelectionBottomSheet({
    required this.items,
    required this.initialValues,
    required this.onServicesSelected,
  });

  @override
  _ServiceSelectionBottomSheetState createState() =>
      _ServiceSelectionBottomSheetState();
}

class _ServiceSelectionBottomSheetState
    extends State<_ServiceSelectionBottomSheet> {
  List<String> selectedServices = [];
  final TextEditingController searchController = TextEditingController();
  List<MultiSelectItem<String>> filteredItems = [];

  @override
  void initState() {
    super.initState();
    selectedServices = List.from(widget.initialValues);
    filteredItems =
        List.from(widget.items); // Create a new list to avoid reference issues
    // Debug print to verify items are loaded
    print('Service selection initialized with ${filteredItems.length} items');
    searchController.addListener(_filterServices);
  }

  void _filterServices() {
    final query = searchController.text.toLowerCase();
    setState(() {
      // Check if widget.items is not empty before filtering
      if (widget.items.isNotEmpty) {
        filteredItems = widget.items
            .where((item) => item.label.toLowerCase().contains(query))
            .toList();
      } else {
        filteredItems = [];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  'Servicios',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Buscar servicios...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filteredItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 48,
                          color: theme.colorScheme.primary.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No hay servicios disponibles',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      final isSelected = selectedServices.contains(item.value);
                      return CheckboxListTile(
                        title: Text(item.label),
                        value: isSelected,
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              selectedServices.add(item.value);
                            } else {
                              selectedServices.remove(item.value);
                            }
                          });
                        },
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: () {
                widget.onServicesSelected(selectedServices);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
              ),
              child: const Text('Seleccionar'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: theme.colorScheme.primary,
          size: 20,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onBackground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
