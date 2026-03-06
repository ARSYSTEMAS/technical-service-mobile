import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/core/enums/ticket_status.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/features/main/screens/menuBottom/tabs_page.dart';
import 'package:tsmobile/models/images_model.dart';
import 'package:tsmobile/models/visit_model.dart';
import 'package:tsmobile/providers/image_provider_close_ticket.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/providers/visit_provider.dart';
import 'package:tsmobile/services/service_ticket_service.dart';
import 'package:tsmobile/widgets/images_loaders/image_uploader_visits.dart';

class CloseTicketForm extends StatefulWidget {
  final Function(DateTime?, String, List<File>, bool) onSave;
  var idTicket;

  CloseTicketForm({required this.onSave, required this.idTicket});

  @override
  _CloseTicketFormState createState() => _CloseTicketFormState();
}

class _CloseTicketFormState extends State<CloseTicketForm> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _observationsController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  List<File> _images = [];
  List<ImageData> _imagesSend = [];
  final ImagePicker _picker = ImagePicker();
  Future<void> _loadTicketFuture = Future.value();
  DateTime? _selectedDate;
  bool isDateInitialized = false;
  bool isObservationsInitialized = false;
  bool _isFormActive = false;
  bool _isLoading = false;
  String? _selectedReason;
  String? _dateError;
  String? _reasonError;
  String? _observationsError;
  List<Visit> visits = [];

  final List<String> _reasons = [
    'Resuelto',
    'Producto irreparable',
    'Fuera de garantía',
    'Cliente no desea reparación',
    'Repuesto no disponible',
    'Ubicación no accesible',
    'Abandono',
    'Otro',
  ];

  Future<void> _pickDate(BuildContext context) async {
    final theme = Theme.of(context);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: theme.colorScheme.primary,
              onPrimary: theme.colorScheme.onPrimary,
              surface: theme.cardColor,
              onSurface: theme.textTheme.bodyLarge?.color ?? Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
        _dateError = null;
      });
    }
  }

  Future<void> _pickImage() async {
    final imagePickerProvider =
        Provider.of<ImageProviderCloseTicketManagement>(context, listen: false);
    imagePickerProvider.setImagePickerActive(true);

    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _images.add(File(image.path));
      });
    }

    imagePickerProvider.setImagePickerActive(false);
  }

  Future<void> _fetchImages() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    // Initialize empty list in case of failure
    setState(() {
      _imagesSend = [];
    });

    // Set timeout and retry parameters
    const int maxRetries = 3;
    const Duration timeout = Duration(seconds: 15);

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final client = http.Client();
        final request = http.Request(
            'GET',
            Uri.parse(
                '${dotenv.env['API_URL']}media?model_type=Ticket&model_id=${widget.idTicket}&collection_name=closed'));

        request.headers.addAll({
          'Content-Type': 'application/json',
          "Accept": "application/json",
          'Authorization': 'Bearer $token',
        });

        // Create a timeout for the request
        final response = await client.send(request).timeout(timeout).then(
            (streamedResponse) => http.Response.fromStream(streamedResponse));

        if (response.statusCode == 200) {
          List<dynamic> data = json.decode(response.body)['data'];
          setState(() {
            _imagesSend = data.map((item) => ImageData.fromJson(item)).toList();
          });
          client.close();
          break; // Success, exit retry loop
        } else {
          print('Error fetching images: ${response.statusCode}');
          if (attempt == maxRetries - 1) {
            // Show toast on last attempt
            Fluttertoast.showToast(
              msg:
                  "No se pudieron cargar las imágenes. Código: ${response.statusCode}",
              toastLength: Toast.LENGTH_LONG,
              gravity: ToastGravity.BOTTOM,
            );
          }
          client.close();
        }
      } catch (e) {
        print('Exception while fetching images (attempt ${attempt + 1}): $e');
        if (attempt == maxRetries - 1) {
          // Show toast on last attempt
          Fluttertoast.showToast(
            msg: "Error de conexión al cargar imágenes. Intente nuevamente.",
            toastLength: Toast.LENGTH_LONG,
            gravity: ToastGravity.BOTTOM,
          );
        }
        // Wait before retry
        if (attempt < maxRetries - 1) {
          await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
        }
      }
    }
  }

  void _resetProvider() {
    Provider.of<ImageProviderCloseTicketManagement>(context, listen: false)
        .clearImages();
  }

  String getFormattedDate(DateTime date) {
    var outputFormat = DateFormat('dd/MM/yyyy');
    return outputFormat.format(date);
  }

  void _validateForm() {
    setState(() {
      _dateError =
          _selectedDate == null ? 'Por favor seleccione una fecha' : null;

      if (_selectedReason == null) {
        _reasonError = 'Por favor seleccione un motivo';
      } else if (_selectedReason == 'Resuelto' &&
          !hasValidVisitsAndServices()) {
        _reasonError =
            'Para marcar como "Resuelto", debe tener al menos una visita con servicios realizados';
      } else {
        _reasonError = null;
      }

      if (_observationsController.text.trim().isEmpty) {
        _observationsError = 'Por favor, ingresa las observaciones';
      } else {
        _observationsError = null;
      }
    });
  }

  bool hasValidVisitsAndServices() {
    if (visits.isEmpty) return false;

    // Verificar si hay al menos una visita con servicios
    bool hasServices = visits.any((visit) => visit.services.isNotEmpty);

    // Si no hay servicios, verificar si hay al menos una visita completada
    if (!hasServices) {
      hasServices = visits.any((visit) => visit.status == 4);
    }

    return hasServices;
  }

  Future<void> _showLoadingDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          content: Row(
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 20),
              Text(
                'Guardando...',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchImages();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    visits = Provider.of<VisitProvider>(context).visits;
  }

  @override
  Widget build(BuildContext context) {
    final serviceUpdateTicket = TicketService();
    final ticketProvider = Provider.of<TicketProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      child: FutureBuilder(
        future: _loadTicketFuture,
        builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Container(
                height: MediaQuery.of(context).size.height,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _loadTicketFuture =
                            ticketProvider.loadTicketById(widget.idTicket);
                      });
                    },
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          } else {
            final item = ticketProvider.ticketInfo;

            if (item == null) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.amber, size: 48),
                    SizedBox(height: 16),
                    Text('No se encontró el ticket'),
                  ],
                ),
              );
            }

            if (!isDateInitialized && item.solutionDate != null) {
              _selectedDate = item.solutionDate!;
              _dateController.text = getFormattedDate(_selectedDate!);
              isDateInitialized = true;
            }
            if (!isObservationsInitialized && item.solutionDetail != null) {
              _observationsController.text = item.solutionDetail ?? '';
              isObservationsInitialized = true;
            }

            return Form(
              key: _formKey,
              child: Card(
                color: theme.cardColor,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Cierre del ticket',
                              textAlign: TextAlign.left,
                              style: AppStyle.txtPoppinsMedium18Black.copyWith(
                                color: theme.textTheme.titleLarge?.color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 120,
                            height: 40,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              icon: Icon(
                                Icons.save,
                                size: 18,
                                color: theme.colorScheme.onPrimary,
                              ),
                              onPressed: () async {
                                _validateForm();
                                if (_selectedDate != null &&
                                    _selectedReason != null &&
                                    _dateError == null &&
                                    _reasonError == null &&
                                    _observationsError == null) {
                                  setState(() => _isLoading = true);
                                  final imageProvider = Provider.of<
                                          ImageProviderCloseTicketManagement>(
                                      context,
                                      listen: false);
                                  List<String> imagePaths =
                                      imageProvider.newImagePaths;

                                  // Validar que haya al menos 1 imagen (nueva o existente)
                                  int existingImages =
                                      imageProvider.initialImagePaths.length;
                                  int totalImages =
                                      imagePaths.length + existingImages;
                                  if (totalImages == 0) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            Icon(Icons.error_outline,
                                                color:
                                                    theme.colorScheme.onError),
                                            const SizedBox(width: 10),
                                            const Expanded(
                                              child: Text(
                                                  'Debe agregar al menos una imagen para cerrar el ticket'),
                                            ),
                                          ],
                                        ),
                                        backgroundColor:
                                            theme.colorScheme.error,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  List<File> imageFiles = imagePaths
                                      .map((path) => File(path))
                                      .toList();
                                  _resetProvider();
                                  try {
                                    await serviceUpdateTicket
                                        .savecloseTicketFormData(
                                      _selectedDate!.toIso8601String(),
                                      _observationsController.text,
                                      imageFiles,
                                      widget.idTicket,
                                      status: _selectedReason == 'Abandono'
                                          ? TicketStatus.rejected
                                          : TicketStatus.resolved,
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                          'Ticket cerrado exitosamente',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                    );

                                    // Mostrar modal de confirmación
                                    bool? isMakeOtherVisit =
                                        await showDialog<bool>(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (BuildContext context) {
                                        return AlertDialog(
                                          title: const Text(
                                              '¿Desea realizar otra visita?'),
                                          content: const Text(
                                              'El ticket se ha cerrado exitosamente. ¿Quieres realizar otra visita?'),
                                          actions: <Widget>[
                                            TextButton(
                                              onPressed: () {
                                                Navigator.of(context).pop(
                                                    false); // No realizar otra visita
                                              },
                                              child: const Text('No'),
                                            ),
                                            TextButton(
                                              onPressed: () {
                                                Navigator.of(context).pop(
                                                    true); // Sí realizar otra visita
                                              },
                                              child: const Text('Sí'),
                                            ),
                                          ],
                                        );
                                      },
                                    );

                                    // Call onSave callback
                                    widget.onSave(
                                      _selectedDate,
                                      _observationsController.text,
                                      imageFiles,
                                      isMakeOtherVisit ?? false,
                                    );
                                  } catch (e) {
                                    print('Error al cerrar ticket: $e');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Error al cerrar el ticket: ${e.toString()}',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  } finally {
                                    setState(() => _isLoading = false);
                                  }
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _dateError ??
                                            _reasonError ??
                                            'Por favor complete todos los campos',
                                        style: TextStyle(fontSize: 16),
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                              label: Text(
                                'Guardar',
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Llamada de Servicio
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.primary.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.confirmation_number_outlined,
                              color: theme.colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Llamada de Servicio: ',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: theme.textTheme.bodyMedium?.color
                                    ?.withOpacity(0.7),
                              ),
                            ),
                            Text(
                              '${item.serviceCallDetail['callID'] ?? 'N/A'}',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _dateController,
                        readOnly: true,
                        style: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Fecha',
                          hintText: 'Selecciona una fecha',
                          errorText: _dateError,
                          prefixIcon: IconButton(
                            icon: Icon(
                              Icons.calendar_today,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                            onPressed: () => _pickDate(context),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: theme.dividerColor,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          labelStyle: TextStyle(
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                          hintStyle: TextStyle(
                            color: theme.textTheme.bodyLarge?.color
                                ?.withOpacity(0.5),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Por favor, selecciona una fecha';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      DropdownButtonFormField<String>(
                        style: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Motivo de cierre',
                          errorText: _reasonError,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: theme.dividerColor,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          labelStyle: TextStyle(
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        value: _selectedReason,
                        items: _reasons.map((String reason) {
                          return DropdownMenuItem<String>(
                            value: reason,
                            child: Text(reason),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedReason = newValue;
                            _reasonError = null;
                          });
                        },
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _observationsController,
                        style: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Observaciones',
                          errorText: _observationsError,
                          hintText: 'Ingresa las observaciones del cierre',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: theme.dividerColor,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          labelStyle: TextStyle(
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                          hintStyle: TextStyle(
                            color: theme.textTheme.bodyLarge?.color
                                ?.withOpacity(0.5),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Por favor, ingresa las observaciones';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      Consumer<ImageProviderCloseTicketManagement>(
                        builder: (context, imageProvider, child) {
                          return ImageUploaderVisits(
                            initialImages: _imagesSend,
                            showAddButton: true,
                            onImageAdded: (path) =>
                                imageProvider.addImage(path),
                            onImageRemoved: (path) =>
                                imageProvider.removeImage(path),
                            externalInitialImagePaths:
                                imageProvider.initialImagePaths,
                            externalNewImages: imageProvider.newImagePaths,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        },
      ),
    );
  }
}
