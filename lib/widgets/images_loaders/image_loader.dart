import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/models/images_model.dart';
import 'package:tsmobile/providers/image_provider_diagnostic.dart';

class ImageUploaderDiagnostic extends StatefulWidget {
  final List<ImageData> initialImages;
  final bool showAddButton;

  ImageUploaderDiagnostic(
      {Key? key, this.initialImages = const [], required this.showAddButton})
      : super(key: key);

  @override
  _ImageUploaderDiagnosticState createState() =>
      _ImageUploaderDiagnosticState();
}

class _ImageUploaderDiagnosticState extends State<ImageUploaderDiagnostic> {
  bool _isPickerActive = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final imageProvider =
          Provider.of<ImageProviderDiagnostic>(context, listen: false);
      imageProvider.setInitialImages(
          widget.initialImages.map((imgData) => imgData.originalUrl).toList());
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickerActive)
      return; // Evitar abrir el selector de imágenes si ya está activo

    setState(() {
      _isPickerActive = true;
    });

    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null && mounted) {
        final imageProvider =
            Provider.of<ImageProviderDiagnostic>(context, listen: false);
        imageProvider.addImage(pickedFile.path);
      }
    } catch (e) {
      print('Error picking image: $e');
    } finally {
      setState(() {
        _isPickerActive = false;
      });
    }
  }

  void _showPickerOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                  ),
                  title: Text(
                    'Seleccionar desde la galería',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  onTap: () {
                    _pickImage(ImageSource.gallery);
                    Navigator.of(context).pop();
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_camera,
                  ),
                  title: Text(
                    'Tomar una foto',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  onTap: () {
                    _pickImage(ImageSource.camera);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant ImageUploaderDiagnostic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialImages != widget.initialImages && mounted) {
      final imageProvider =
          Provider.of<ImageProviderDiagnostic>(context, listen: false);
      imageProvider.setInitialImages(
          widget.initialImages.map((imgData) => imgData.originalUrl).toList());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ImageProviderDiagnostic>(
      builder: (context, imageProvider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showAddButton) // Mostrar condicionalmente el botón
              ElevatedButton.icon(
                onPressed: () => _showPickerOptions(context),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(Icons.camera_alt,
                    color: Theme.of(context).colorScheme.onPrimary),
                label: Text('Añadir imágenes',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary)),
              ),
            if (imageProvider.initialImagePaths.isNotEmpty ||
                imageProvider.newImagePaths.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'Imágenes cargadas:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Wrap(
                    children: [
                      ...imageProvider.initialImagePaths.map((path) {
                        return Stack(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Image.network(
                                path,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                      ...imageProvider.newImagePaths.map((path) {
                        return Stack(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: _isUrl(path)
                                  ? Image.network(
                                      path,
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.file(
                                      File(path),
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            Positioned(
                              right: 0,
                              child: GestureDetector(
                                onTap: () => imageProvider.removeImage(path),
                                child: const Icon(Icons.remove_circle,
                                    color: Colors.red),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  bool _isUrl(String path) {
    try {
      Uri uri = Uri.parse(path);
      return uri.isAbsolute && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }
}
