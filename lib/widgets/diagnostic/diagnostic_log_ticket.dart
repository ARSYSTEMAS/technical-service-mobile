import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/theme/tema.dart';
import 'package:tsmobile/models/images_model.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/providers/image_provider_diagnostic.dart';
import 'package:tsmobile/services/service_ticket_service.dart';
import 'package:http/http.dart' as http;
import 'package:tsmobile/widgets/images_loaders/image_loader.dart';
import 'package:tsmobile/widgets/images_loaders/image_uploader_visits.dart';

class DiagnosticForm extends StatefulWidget {
  final Function(DateTime?, String, List<File>) onSave;
  var idTicket;

  DiagnosticForm({required this.onSave, required this.idTicket});

  @override
  _DiagnosticFormState createState() => _DiagnosticFormState();
}

class _DiagnosticFormState extends State<DiagnosticForm> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _observationsController = TextEditingController();
  late List<File> _images = [];
  final ValueNotifier<List<ImageData>> _imagesSendNotifier = ValueNotifier([]);
  final ImagePicker _picker = ImagePicker();
  late Future<void> _loadTicketFuture;
  DateTime? _selectedDate;
  bool isDateInitialized = false;
  bool isObservationsInitialized = false;
  bool _isFormActive = false;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _loadTicketFuture = _loadData();
    // Cargar imágenes al iniciar el widget
    _fetchImages();
  }

  Future<void> _loadData() async {
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    await ticketProvider.loadTicketById(widget.idTicket);
  }

  Future<void> _fetchImages() async {
    final imagePickerProvider =
        Provider.of<ImageProviderDiagnostic>(context, listen: false);
    await imagePickerProvider.loadImages(widget.idTicket);
  }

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
      });
    }
  }

  Future<void> _pickImage() async {
    final imagePickerProvider =
        Provider.of<ImageProviderDiagnostic>(context, listen: false);
    imagePickerProvider.setImagePickerActive(true);

    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      imagePickerProvider.addImage(image.path);
    }
  }

  Future<void> _removeImage(int index) async {
    final imagePickerProvider =
        Provider.of<ImageProviderDiagnostic>(context, listen: false);
    if (index < _imagesSendNotifier.value.length) {
      final imageToRemove = _imagesSendNotifier.value[index];
      imagePickerProvider.removeImage(imageToRemove.originalUrl);
      setState(() {
        _imagesSendNotifier.value.removeAt(index);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fetchImages();
  }

  Future<void> _showLoadingDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible:
          false, // El usuario no puede cerrar el diálogo tocando fuera de él
      builder: (BuildContext context) {
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Guardando...'),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final serviceUpdateTicket = TicketService();
    final ticketProvider = Provider.of<TicketProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Consumer<TicketProvider>(
      builder: (context, ticketProvider, child) {
        return Consumer<ImageProviderDiagnostic>(
          builder: (context, imageProvider, child) {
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
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 48),
                          const SizedBox(height: 16),
                          Text('Error: ${snapshot.error}'),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _loadTicketFuture = _loadData();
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

                    if (!isDateInitialized && item.diagnosisDate != null) {
                      _selectedDate = item.diagnosisDate;
                      _dateController.text =
                          DateFormat('dd/MM/yyyy').format(_selectedDate!);
                      isDateInitialized = true;
                    }
                    if (!isObservationsInitialized &&
                        item.diagnosisDetail != null) {
                      _observationsController.text = item.diagnosisDetail ?? '';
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
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Diagnóstico',
                                    textAlign: TextAlign.left,
                                    style: AppStyle.txtPoppinsMedium18Black
                                        .copyWith(
                                      color: theme.textTheme.titleLarge?.color,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    height: 40,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            theme.colorScheme.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                      ),
                                      icon: Icon(
                                        Icons.save,
                                        color: theme.colorScheme.onPrimary,
                                        size: 18,
                                      ),
                                      onPressed: () async {
                                        if (!_formKey.currentState!
                                            .validate()) {
                                          return;
                                        }

                                        _showLoadingDialog(context);

                                        final imageProvider = Provider.of<
                                                ImageProviderDiagnostic>(
                                            context,
                                            listen: false);

                                        List<String> imagePaths =
                                            List<String>.from(
                                                imageProvider.newImagePaths);

                                        List<File> imageFiles = imagePaths
                                            .map((path) => File(path))
                                            .toList();

                                        int existingImages =
                                            imageProvider.existingImagesCount;

                                        // Validar que haya al menos 1 imagen (ya sea existente o nueva)
                                        final totalImages =
                                            imageFiles.length + existingImages;

                                        if (totalImages == 0) {
                                          // Mostrar mensaje de error
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Row(
                                                children: [
                                                  Icon(Icons.error_outline,
                                                      color: theme
                                                          .colorScheme.onError),
                                                  const SizedBox(width: 10),
                                                  const Expanded(
                                                    child: Text(
                                                        'Debe agregar al menos una imagen para guardar el diagnóstico'),
                                                  ),
                                                ],
                                              ),
                                              backgroundColor:
                                                  theme.colorScheme.error,
                                              duration:
                                                  const Duration(seconds: 4),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          );
                                        }

                                        if (_selectedDate != null &&
                                            totalImages > 0) {
                                          bool success =
                                              await serviceUpdateTicket
                                                  .saveFormData(
                                            _selectedDate!.toIso8601String(),
                                            _observationsController.text,
                                            imageFiles,
                                            widget.idTicket,
                                          );
                                          //  bool success = false;
                                          if (success) {
                                            await _fetchImages();
                                            setState(() {
                                              imageProvider.clearImages();
                                            });
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: const Text(
                                                    'Diagnóstico guardado exitosamente'),
                                                backgroundColor:
                                                    theme.colorScheme.primary,
                                              ),
                                            );
                                          } else {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: const Text(
                                                    'Error al guardar el diagnóstico'),
                                                backgroundColor:
                                                    theme.colorScheme.error,
                                              ),
                                            );
                                          }
                                          await ticketProvider
                                              .loadTicketById(widget.idTicket);
                                        }

                                        Navigator.of(context).pop();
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
                              const SizedBox(height: 24),
                              TextFormField(
                                controller: _dateController,
                                readOnly: true,
                                style: TextStyle(
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Fecha',
                                  labelStyle: TextStyle(
                                    color: theme.textTheme.bodyLarge?.color,
                                  ),
                                  hintText: 'Selecciona una fecha',
                                  hintStyle: TextStyle(
                                    color: theme.textTheme.bodyLarge?.color
                                        ?.withOpacity(0.5),
                                  ),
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
                                  filled: true,
                                  fillColor: theme.cardColor,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Por favor, selecciona una fecha';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              TextFormField(
                                controller: _observationsController,
                                maxLines: 4,
                                style: TextStyle(
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Observaciones',
                                  labelStyle: TextStyle(
                                    color: theme.textTheme.bodyLarge?.color,
                                  ),
                                  hintText:
                                      'Ingresa las observaciones del diagnóstico',
                                  hintStyle: TextStyle(
                                    color: theme.textTheme.bodyLarge?.color
                                        ?.withOpacity(0.5),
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
                                  filled: true,
                                  fillColor: theme.cardColor,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Por favor, ingresa las observaciones';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              ValueListenableBuilder<List<ImageData>>(
                                valueListenable: _imagesSendNotifier,
                                builder: (context, imagesSend, child) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 8),
                                      ImageUploaderDiagnostic(
                                        initialImages: imagesSend,
                                        showAddButton: true,
                                      ),
                                    ],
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
          },
        );
      },
    );
  }
}
