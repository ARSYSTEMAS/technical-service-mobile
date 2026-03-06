import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/providers/image_provider_visit.dart';
import 'package:tsmobile/models/images_model.dart';

class ImageUploaderVisits extends StatefulWidget {
  final List<ImageData> initialImages;
  final bool showAddButton;
  final Function(String)? onImageAdded;
  final Function(String)? onImageRemoved;
  final List<String>? externalNewImages;
  final List<String>? externalInitialImagePaths;

  ImageUploaderVisits({
    Key? key,
    this.initialImages = const [],
    this.showAddButton = true,
    this.onImageAdded,
    this.onImageRemoved,
    this.externalNewImages,
    this.externalInitialImagePaths,
  }) : super(key: key);

  @override
  _ImageUploaderVisitsState createState() => _ImageUploaderVisitsState();
}

class _ImageUploaderVisitsState extends State<ImageUploaderVisits> {
  bool _isPickerActive = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (widget.onImageAdded == null) {
        final imageProvider =
            Provider.of<ImagesVisitProviderModel>(context, listen: false);
        imageProvider.setInitialImages(widget.initialImages
            .map((imgData) => imgData.originalUrl)
            .toList());
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickerActive) return;

    setState(() {
      _isPickerActive = true;
    });

    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null && mounted) {
        if (widget.onImageAdded != null) {
          widget.onImageAdded!(pickedFile.path);
        } else {
          final imageProvider =
              Provider.of<ImagesVisitProviderModel>(context, listen: false);
          imageProvider.addImage(pickedFile.path);
        }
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
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(Icons.photo_library),
                title: Text('Seleccionar desde la galería'),
                onTap: () {
                  _pickImage(ImageSource.gallery);
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_camera),
                title: Text('Tomar una foto'),
                onTap: () {
                  _pickImage(ImageSource.camera);
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // If using external state management
    if (widget.onImageAdded != null) {
      final initialPaths = widget.externalInitialImagePaths ?? [];
      final newPaths = widget.externalNewImages ?? [];
      return _buildContent(context, initialPaths, newPaths, true);
    }

    // Default: use internal provider
    return Consumer<ImagesVisitProviderModel>(
      builder: (context, imageProvider, child) {
        return _buildContent(
          context,
          imageProvider.initialImagePaths,
          imageProvider.newImagePaths,
          false,
          internalProvider: imageProvider,
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<String> initialPaths,
    List<String> newPaths,
    bool isExternal, {
    ImagesVisitProviderModel? internalProvider,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showAddButton)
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
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onPrimary)),
          ),
        if (initialPaths.isNotEmpty || newPaths.isNotEmpty)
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
                  ...initialPaths.map((path) {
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
                  ...newPaths.map((path) {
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
                            onTap: () {
                              if (isExternal && widget.onImageRemoved != null) {
                                widget.onImageRemoved!(path);
                              } else if (internalProvider != null) {
                                internalProvider.removeImage(path);
                              }
                            },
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
