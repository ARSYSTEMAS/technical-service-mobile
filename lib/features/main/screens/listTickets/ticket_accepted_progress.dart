import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/features/main/screens/chat/chat_service_screen.dart';
import 'package:tsmobile/models/images_model.dart';
import 'package:tsmobile/features/main/screens/listTickets/list_tickets_page.dart';
import 'package:tsmobile/models/visit_model.dart';

import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/providers/visit_provider.dart';
import 'package:tsmobile/widgets/client_detail_card.dart';
import 'package:tsmobile/widgets/close_ticket/close_ticket_form.dart';
import 'package:http/http.dart' as http;
import 'package:tsmobile/widgets/visits/repair_log_form.dart';
import 'package:tsmobile/widgets/ticket_detail_card.dart';
import '../../../../widgets/diagnostic/diagnostic_log_ticket.dart';
import 'package:geocoding/geocoding.dart';
import 'package:tsmobile/core/enums/ticket_status.dart';
import 'package:easy_stepper/easy_stepper.dart';
import 'package:tsmobile/core/enums/branch.dart';

class TicketAcceptedProgressDetailPage extends StatefulWidget {
  final String ticketId;
  static const String route = 'ticket-accepted-decline-ticket-route';
  const TicketAcceptedProgressDetailPage({super.key, this.ticketId = '0'});

  @override
  _TicketDetailPageState createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketAcceptedProgressDetailPage> {
  DateTime? _selectedDate;
  late Future<void> _loadDataFuture;
  int activeStep = 0;
  bool isChatEnabled = true;
  bool _isLoading = true;
  bool _hasDiagnostic = false;

  // Método para cambiar el paso activo
  void _changeActiveStep(int step) {
    setState(() {
      activeStep = step;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadDataFuture = _loadData();
  }

  int _getInitialStepFromStatus(int status) {
    switch (status) {
      case 1: // newTicket
        return 0; // General
      case 2: // closed
      case 7: // resolved
      case 9: // closed sap
        return 0; // General instead of Cierre
      case 4: // inProgress
        return 1; // Visits
      case 3: // rejected
      case 5: // paused
      case 6: // cancelled
      case 8: // reassigned
        return 0; // General
      default:
        return 0; // General
    }
  }

  bool _isStepEnabled(int step, int status) {
    switch (status) {
      case 3: // rejected
      case 5: // paused
      case 6: // cancelled
      case 8: // reassigned
      case 2: // closed
      case 9: // closed sap
        return step == 0; // Only General step is enabled
      default:
        return true; // All steps are enabled
    }
  }

  Widget _buildCustomStep({
    required IconData icon,
    required bool isActive,
    required bool isCompleted,
  }) {
    final theme = Theme.of(context);
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: isCompleted ? theme.colorScheme.primary : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: isCompleted || isActive
              ? theme.colorScheme.primary
              : theme.disabledColor.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          color: isCompleted
              ? theme.colorScheme.onPrimary
              : isActive
                  ? theme.colorScheme.primary
                  : theme.disabledColor,
          size: 24,
        ),
      ),
    );
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Provider.of<TicketProvider>(context, listen: false)
          .loadTicketById(widget.ticketId);
      await Provider.of<VisitProvider>(context, listen: false)
          .fetchVisitsByTicket(widget.ticketId);

      // Set initial step and chat status based on ticket status
      final ticketProvider =
          Provider.of<TicketProvider>(context, listen: false);
      if (ticketProvider.ticketInfo != null) {
        setState(() {
          activeStep =
              _getInitialStepFromStatus(ticketProvider.ticketInfo!.status);

          // Disable chat for rejected, paused, cancelled, and reassigned tickets
          isChatEnabled = !(ticketProvider.ticketInfo!.status == 3 ||
              ticketProvider.ticketInfo!.status == 5 ||
              ticketProvider.ticketInfo!.status == 6 ||
              ticketProvider.ticketInfo!.status == 8);
        });

        // Check for diagnostic data completion
        try {
          final images = await _fetchAllImages();
          if (mounted) {
            setState(() {
              _hasDiagnostic = images['diagnostic']?.isNotEmpty ?? false;
            });
          }
        } catch (e) {
          print('Error checking diagnostic images: $e');
        }
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<Map<String, List<ImageData>>> _fetchAllImages() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    final budgetResponse = await http.get(
      Uri.parse(
          '${dotenv.env['API_URL']}media?model_type=Ticket&model_id=${widget.ticketId}&collection_name=diagnostic'),
      headers: {
        'Content-Type': 'application/json',
        "Accept": "application/json",
        'Authorization': 'Bearer $token',
      },
    );

    if (budgetResponse.statusCode == 200) {
      List<dynamic> budgetData = json.decode(budgetResponse.body)['data'];
      return {
        'diagnostic':
            budgetData.map((item) => ImageData.fromJson(item)).toList(),
      };
    } else {
      throw Exception('Error fetching images');
    }
  }

  Widget _buildSkeletonLoading() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text('Error: $error'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadData,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        title: Consumer<TicketProvider>(
          builder: (context, ticketProvider, child) {
            final ticket = ticketProvider.ticketInfo;
            if (ticket == null) {
              return const Text('Cargando...');
            }
            return Text(
              '#${ticket.id} - ${ticket.serviceCallDetail['custmrName'] ?? 'Cliente'}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
              overflow: TextOverflow.ellipsis,
            );
          },
        ),
        actions: [
          if (isChatEnabled)
            IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(ticketId: widget.ticketId),
                  ),
                );
              },
              icon: const FaIcon(
                FontAwesomeIcons.comments,
                size: 24,
              ),
              tooltip: 'Chat con el cliente',
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: FutureBuilder(
          future: _loadDataFuture,
          builder: (context, snapshot) {
            if (_isLoading) {
              return _buildSkeletonLoading();
            }

            if (snapshot.hasError) {
              return _buildErrorState(snapshot.error.toString());
            }

            return Consumer2<TicketProvider, VisitProvider>(
              builder: (context, ticketProvider, visitProvider, child) {
                final ticket = ticketProvider.ticketInfo;
                final visits = visitProvider.visits;

                if (ticket == null) {
                  return const Center(child: Text('No se encontró el ticket'));
                }

                final ticketStatus = ticket.status;

                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: EasyStepper(
                        activeStep: activeStep,
                        direction: Axis.horizontal,
                        stepShape: StepShape.rRectangle,
                        stepBorderRadius: 15,
                        borderThickness: 2,
                        padding: const EdgeInsets.all(20),
                        stepRadius: 28,
                        finishedStepTextColor: Theme.of(context).disabledColor,
                        activeStepTextColor:
                            Theme.of(context).brightness == Brightness.light
                                ? Theme.of(context).colorScheme.onSurface
                                : Theme.of(context).disabledColor,
                        activeStepBackgroundColor: Colors.transparent,
                        unreachedStepBackgroundColor: Colors.transparent,
                        finishedStepBackgroundColor: Colors.transparent,
                        activeStepBorderColor: Colors.transparent,
                        unreachedStepBorderColor: Colors.transparent,
                        finishedStepBorderColor: Colors.transparent,
                        showLoadingAnimation: false,
                        steps: [
                          EasyStep(
                            customStep: _buildCustomStep(
                              icon: Icons.info_outline,
                              isActive: activeStep == 0,
                              isCompleted: true,
                            ),
                            title: 'General',
                            enabled: _isStepEnabled(0, ticketStatus),
                          ),
                          EasyStep(
                            customStep: _buildCustomStep(
                              icon: Icons.calendar_today,
                              isActive: activeStep == 1,
                              isCompleted: visits.isNotEmpty,
                            ),
                            title: 'Visitas',
                            enabled: _isStepEnabled(1, ticketStatus),
                          ),
                          EasyStep(
                            customStep: _buildCustomStep(
                              icon: Icons.medical_services_outlined,
                              isActive: activeStep == 2,
                              isCompleted: _hasDiagnostic,
                            ),
                            title: 'Diagnóstico',
                            enabled: _isStepEnabled(2, ticketStatus),
                          ),
                          EasyStep(
                            customStep: _buildCustomStep(
                              icon: Icons.check_circle_outline,
                              isActive: activeStep == 3,
                              isCompleted:
                                  ticketStatus == 2 || ticketStatus == 7,
                            ),
                            title: 'Cierre',
                            enabled: _isStepEnabled(3, ticketStatus),
                          ),
                        ],
                        onStepReached: (index) {
                          if (index == 2 && visits.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                    'Para agregar el Diagnóstico debe al menos haber realizado una visita'),
                                backgroundColor:
                                    Theme.of(context).colorScheme.error,
                              ),
                            );
                            return;
                          }
                          if (_isStepEnabled(index, ticketStatus)) {
                            setState(() => activeStep = index);
                          }
                        },
                      ),
                    ),
                    if (!_isStepEnabled(activeStep, ticketStatus))
                      Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Theme.of(context).colorScheme.error),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: Theme.of(context).colorScheme.error),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Este paso no está disponible para tickets ${TicketStatus.fromId(ticketStatus).displayName.toLowerCase()}',
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: IndexedStack(
                        index: activeStep,
                        children: [
                          _TicketDetailProgress(
                            ticketInfo: ticket,
                            key: ValueKey('detail_${ticket.id}'),
                          ),
                          RepairLogFormData(
                            ticketId: widget.ticketId,
                          ),
                          visits.isNotEmpty
                              ? DiagnosticForm(
                                  idTicket: widget.ticketId,
                                  onSave: (DateTime? date, String observations,
                                      List<File> images) {
                                    setState(() {
                                      _hasDiagnostic = true;
                                    });
                                  },
                                )
                              : Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.warning_amber_rounded,
                                          size: 64,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .error,
                                        ),
                                        const SizedBox(height: 20),
                                        Text(
                                          'Para agregar el Diagnóstico debe al menos haber realizado una visita.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error,
                                              ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 20),
                                        ElevatedButton(
                                          onPressed: () {
                                            setState(() {
                                              activeStep = 1;
                                            });
                                          },
                                          child: const Text('Ir a Visitas'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          CloseTicketForm(
                            idTicket: widget.ticketId,
                            onSave: (DateTime? date, String observations,
                                List<File> images, bool makeOtherVisit) {
                              if (makeOtherVisit) {
                                _changeActiveStep(1);
                                Provider.of<VisitProvider>(context,
                                        listen: false)
                                    .fetchVisitsByTicket(widget.ticketId);
                              }
                            },
                          )
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return ListTile(
      title: Text(_selectedDate == null
          ? 'Seleccionar Fecha'
          : 'Fecha: ${_selectedDate!.toLocal()}'.split(' ')[0]),
      trailing: const Icon(Icons.calendar_today),
      onTap: () async {
        DateTime? picked = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2101),
        );
        if (picked != null && picked != _selectedDate) {
          setState(() {
            _selectedDate = picked;
          });
        }
      },
    );
  }

  Widget _buildDropdown(String hint, List<String> options) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: hint,
        border: const OutlineInputBorder(),
      ),
      items: options.map((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value),
        );
      }).toList(),
      onChanged: (newValue) {
        // Lógica para manejar el cambio
      },
    );
  }
}

class _TicketDetailProgress extends StatelessWidget {
  final dynamic ticketInfo;
  const _TicketDetailProgress({super.key, required this.ticketInfo});

  bool _isClientDetailsEnabled(int status) {
    switch (status) {
      case 3: // rejected
      case 5: // paused
      case 6: // cancelled
      case 8: // reassigned
        return false;
      default:
        return true;
    }
  }

  Widget _buildClosedTicketSummary(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ticket Cerrado',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Fecha de cierre: ${DateFormat('dd/MM/yyyy HH:mm').format(ticketInfo.updatedAt)}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Consumer<VisitProvider>(
            builder: (context, visitProvider, child) {
              final visits = visitProvider.visits;
              if (visits.isEmpty) {
                return Text(
                  'No hay registros de visitas disponibles',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: visits.map((visit) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Visita del ${DateFormat('dd/MM/yyyy').format(visit.createdAt)}',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                        if (visit.observations != null &&
                            visit.observations!.isNotEmpty)
                          Text(
                            visit.observations!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Check if ticket is closed
    final isClosed = ticketInfo.status == 2 ||
        ticketInfo.status == 9 ||
        ticketInfo.status == 7;

    return SafeArea(
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: TicketDetailCard(
                        ticketId: ticketInfo.id?.toString() ?? 'N/A',
                        branchName: Branch.fromCode(
                                ticketInfo.serviceCallDetail['U_DK_TIENDA'] ??
                                    'CC0001')
                            .name,
                        model: ticketInfo.serviceCallDetail['model'] ?? 'N/A',
                        manufSN:
                            ticketInfo.serviceCallDetail['manufSN'] ?? 'N/A',
                      ),
                    ),
                    if (isClosed)
                      _buildClosedTicketSummary(context)
                    else if (_isClientDetailsEnabled(ticketInfo.status))
                      ClienteHandler(ticketInfo: ticketInfo)
                    else
                      Container(
                        margin: const EdgeInsets.symmetric(
                            vertical: 8.0, horizontal: 4.0),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: Theme.of(context).colorScheme.onSurface),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Los detalles del cliente no están disponibles para tickets ${TicketStatus.fromId(ticketInfo.status).displayName.toLowerCase()}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClienteHandler extends StatefulWidget {
  final dynamic ticketInfo;

  const ClienteHandler({super.key, required this.ticketInfo});

  @override
  _ClienteHandlerState createState() => _ClienteHandlerState();
}

class _ClienteHandlerState extends State<ClienteHandler> {
  String _address = 'Unknown';
  late final Future<void> _addressFuture;

  @override
  void initState() {
    super.initState();
    final latitude =
        widget.ticketInfo.serviceCallDetail['latitude']?.toString();
    final longitude =
        widget.ticketInfo.serviceCallDetail['longitude']?.toString();

    if (latitude != null && longitude != null) {
      _addressFuture = _getAddressFromCoordinates(
        double.parse(latitude),
        double.parse(longitude),
      );
    } else {
      _addressFuture = Future.value();
    }
  }

  Future<void> _getAddressFromCoordinates(
      double latitude, double longitude) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(latitude, longitude);
      Placemark place = placemarks[0];
      if (mounted) {
        setState(() {
          _address =
              "${place.street}, ${place.locality}, ${place.postalCode}, ${place.country}";
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _address = "No se pudo obtener la dirección";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final latitude =
        widget.ticketInfo.serviceCallDetail['latitude']?.toString();
    final longitude =
        widget.ticketInfo.serviceCallDetail['longitude']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      child: FutureBuilder(
        future: _addressFuture,
        builder: (context, snapshot) {
          return ClienteDetailCard(
            address: widget
                    .ticketInfo.serviceCallDetail['REFERENCE_DIRECTORY'] ??
                '${widget.ticketInfo.serviceCallDetail['City']}, ${widget.ticketInfo.serviceCallDetail['Street']}',
            phoneNumber:
                widget.ticketInfo.serviceCallDetail['Telephone'] ?? 'No tiene',
            email:
                widget.ticketInfo.serviceCallDetail['BPE_Mail'] ?? 'No tiene',
            geolocation: _address,
            latitude: double.tryParse(latitude ?? '0.0') ?? 0.0,
            longitude: double.tryParse(longitude ?? '0.0') ?? 0.0,
            onAddressChanged: (newAddress) {
              setState(() {
                _address = newAddress;
              });
            },
          );
        },
      ),
    );
  }
}
