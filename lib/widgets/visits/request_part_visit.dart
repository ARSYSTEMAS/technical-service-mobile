import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/models/images_model.dart';
import 'package:tsmobile/models/part_request_model.dart';
import 'package:http/http.dart' as http;
import 'package:tsmobile/models/visit_model.dart';
import 'package:tsmobile/providers/image_provider_new.dart';
import 'package:tsmobile/providers/image_provider_spare_parts.dart';
import 'package:tsmobile/providers/provider_invoice_spare_parts.dart';
import 'package:tsmobile/providers/provider_technical_buy_spare_parts.dart';
import 'package:tsmobile/services/send_file_service.dart';

import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:tsmobile/widgets/buy_spare_parts/buy_spare_part.dart';
import 'package:tsmobile/widgets/buy_spare_presupuest/buy_spare_part_presupuest.dart';
import 'package:tsmobile/widgets/final_report_buy_parts/final_report_buy_parts.dart';
import 'package:tsmobile/widgets/image_uploader_new.dart';
import 'package:tsmobile/widgets/images_loaders/image_uploader_spare_parts.dart';
import 'package:tsmobile/widgets/invoice_spare_parts/invoice_spare_parts.dart';
import 'package:tsmobile/widgets/parts_inventory/parts_inventory.dart';

class RepuestoScreen extends StatefulWidget {
  final Visit visit;

  RepuestoScreen({required this.visit});

  @override
  _RepuestoScreenState createState() => _RepuestoScreenState();
}

class _RepuestoScreenState extends State<RepuestoScreen> {
  List<Repuesto> repuestos = [];
  String repuestoName = '';
  List<String> imagePaths = [];
  List<Repuesto> partRequests = [];
  final ImagePicker _picker = ImagePicker();
  final Map<int, List<String>> _imagePaths = {};
  bool _isSubmitting = false;
  bool _isImagePickerActive = false;
  final TextEditingController _repuestoController = TextEditingController();
  final TextEditingController _comentariosGeneralesController =
      TextEditingController();

  bool _isLoading = true; // Añadir estado de carga
  @override
  void initState() {
    super.initState();
    _fetchPartRequests();
  }

  Future<void> _fetchPartRequests() async {
    setState(() {
      _isLoading = true;
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');
    final response = await http.get(
      Uri.parse(
          '${dotenv.env['API_URL']}part-requests?technical_visit_id=${widget.visit.id}&page=1'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final responseBody = json.decode(response.body);
    print('response $responseBody');

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      if (data.containsKey('data')) {
        final List<dynamic> partRequestsJson = data['data'];
        if (mounted) {
          setState(() {
            partRequests = partRequestsJson
                .map((json) => Repuesto.fromJson(json))
                .toList();
            _isLoading = false;
          });
        }
      }
    } else {
      print('Error fetching part requests: ${response.body}');
      if (mounted) {
        setState(() {
          partRequests = [];
          _isLoading = false;
        });
      }
    }
  }

  void _pickImage(int index, ImageProviderSpareParts imageProvider) async {
    if (_isImagePickerActive) return; // No abrir si ya está activo
    _isImagePickerActive = true;
    try {
      final pickedFile =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        imageProvider.addImage(pickedFile.path);
      }
    } catch (e) {
      print('Error picking image: $e');
    } finally {
      _isImagePickerActive = false;
    }
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'OK',
          onPressed: ScaffoldMessenger.of(context).hideCurrentSnackBar,
        ),
      ),
    );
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

  Future<void> _submitForm2() async {
    final imageProvider =
        Provider.of<ImageProviderSparePartsNew>(context, listen: false);
    final List<File> imageFiles =
        imageProvider.newImagePaths.map((path) => File(path)).toList();
    if (_repuestoController.text.isEmpty ||
        _comentariosGeneralesController.text.isEmpty) {
      _showToast('Por favor, complete todos los campos.');
      return;
    }

    setState(() {
      _isSubmitting = true; // Mostrar indicador de envío
    });

    Map<String, dynamic> repuestos = {
      "technical_visit_id": widget.visit.id,
      "name": _repuestoController.text,
      "observation": _comentariosGeneralesController.text,
    };

    var serviceVisit = VisitService();
    print('iamges files ${imageFiles}');

    var res = await serviceVisit.sendUpdateDataVisitPartRequest(
        repuestos, widget.visit.id, imageFiles);

    if (res) {
      _fetchPartRequests();
    }
    setState(() {
      _isSubmitting = false; // Ocultar indicador de envío
    });

    Navigator.pop(context); // Cerrar el modal después del envío
  }

// Variable para manejar el estado de envío

  void _submitForm() async {
    setState(() {
      _isSubmitting = true; // Mostrar indicador de carga
    });

    final imageProvider =
        Provider.of<ImageProviderSparePartsNew>(context, listen: false);
    final List<File> imageFiles =
        imageProvider.newImagePaths.map((path) => File(path)).toList();
    if (_repuestoController.text.isEmpty ||
        _comentariosGeneralesController.text.isEmpty) {
      _showToast('Por favor, complete todos los campos.');
      return;
    }

    // Mostrar el diálogo de carga
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text("Guardando..."),
            ],
          ),
        );
      },
    );
    try {
      var serviceVisit = VisitService();
      print('iamges files ${imageFiles}');

      Map<String, dynamic> repuestos = {
        "technical_visit_id": widget.visit.id,
        "name": _repuestoController.text,
        "observation": _comentariosGeneralesController.text,
      };
      var res = await serviceVisit.sendUpdateDataVisitPartRequest(
          repuestos, widget.visit.id, imageFiles);
      // Luego de obtener la respuesta del servicio, limpiar los controladores
      _repuestoController.clear();
      _comentariosGeneralesController.clear();
      // Limpiar las imágenes cargadas
      Provider.of<ImageProviderSparePartsNew>(context, listen: false)
          .clearImages();

      // Mostrar un mensaje de éxito
      Fluttertoast.showToast(
        msg: "Solicitud enviada exitosamente",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.green,
        textColor: Colors.white,
        fontSize: 16.0,
      );
      await _fetchPartRequests();
    } catch (e) {
      // Manejo de errores
      print('Error al enviar la solicitud: $e');
      Fluttertoast.showToast(
        msg: "Error al enviar la solicitud",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.red,
        textColor: Colors.white,
        fontSize: 16.0,
      );
    } finally {
      setState(() {
        _isSubmitting = false; // Ocultar indicador de carga
      });

      // Cerrar el diálogo de carga
      Navigator.of(context).pop();

      // Cerrar el modal bottom sheet
      Navigator.of(context).pop();
    }
  }

  void _openRepuestoForm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 16.0,
                left: 16.0,
                right: 16.0,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16.0,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Solicitud de repuesto',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Información necesaria',
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _repuestoController,
                      decoration: InputDecoration(
                        labelText: 'Nombre del repuesto',
                        labelStyle: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface),
                        hintText: 'Ingrese el nombre del repuesto',
                        prefixIcon: const Icon(Icons.build),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: Color(0xff051937)),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingrese el nombre del repuesto';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _comentariosGeneralesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Observaciones',
                        labelStyle: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface),
                        hintText: 'Ingrese las observaciones',
                        prefixIcon: const Icon(Icons.note),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.primary),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingrese las observaciones';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Imágenes del repuesto',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ImageUploaderSparePartsNew(
                      initialImages: [],
                    ),
                    const SizedBox(height: 24),
                    if (_isSubmitting)
                      const Center(
                        child: CircularProgressIndicator(),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                if (_repuestoController.text.isEmpty ||
                                    _comentariosGeneralesController
                                        .text.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Por favor complete todos los campos'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }
                                _submitForm();
                              },
                              style: ElevatedButton.styleFrom(
                                foregroundColor:
                                    Theme.of(context).colorScheme.onPrimary,
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: Text(
                                'Enviar solicitud',
                                style: TextStyle(
                                  color:
                                      Theme.of(context).colorScheme.onPrimary,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<List<ImageData>> getImagesForRequest(int requestPart) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    final response = await http.get(
      Uri.parse(
          '${dotenv.env['API_URL']}?model_type=PartRequest&model_id=$requestPart&collection_name=part'),
      headers: {
        'Content-Type': 'application/json',
        "Accept": "application/json",
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(response.body)['data'];
      return data.map((item) => ImageData.fromJson(item)).toList();
    } else {
      // Manejar errores
      print('Error fetching images: ${response.statusCode}');
      return []; // Retornar una lista vacía en caso de error
    }
  }

  bool _isUrl(String path) {
    try {
      Uri uri = Uri.parse(path);
      return uri.isAbsolute && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: IntrinsicWidth(
                child: ElevatedButton.icon(
                  onPressed: _openRepuestoForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 20),
                    minimumSize:
                        const Size(100, 48), // Tamaño mínimo consistente
                  ),
                  icon: Icon(Icons.add,
                      color: Theme.of(context).colorScheme.onPrimary),
                  label: Text(
                    'Solicitar nuevo repuesto',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: IntrinsicWidth(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PartsInventory(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 20),
                    minimumSize: const Size(100, 48), // Mismo tamaño mínimo
                  ),
                  icon: Icon(Icons.search,
                      color: Theme.of(context).colorScheme.onPrimary),
                  label: Text(
                    'Inventario de Respuesto',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 16,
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
}
