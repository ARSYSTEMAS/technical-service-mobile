import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/models/images_model.dart';

class ImageProviderCloseTicketManagement with ChangeNotifier {
  List<String> _initialImagePaths = [];
  List<String> _newImagePaths = [];
  bool _isImagePickerActive = false;
  bool get isImagePickerActive => _isImagePickerActive;

  List<String> get initialImagePaths => _initialImagePaths;
  List<String> get newImagePaths => _newImagePaths;

  void setInitialImages(List<String> paths) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialImagePaths = paths;
      notifyListeners();
    });
  }

  void setImagePickerActive(bool isActive) {
    _isImagePickerActive = isActive;
    notifyListeners();
  }

  void resetImage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _newImagePaths.clear();
      _initialImagePaths.clear();
      notifyListeners();
    });
  }

  void addImage(String path) {
    _newImagePaths.add(path);
    notifyListeners();
  }

  void removeImage(String path) {
    if (_initialImagePaths.contains(path)) {
      _initialImagePaths.remove(path);
    } else {
      _newImagePaths.remove(path);
    }
    notifyListeners();
  }

  void clearImages() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialImagePaths.clear();
      _newImagePaths.clear();
      notifyListeners();
    });
  }

  // Método para cargar imágenes existentes
  Future<void> loadImages(String ticketId) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      final response = await http.get(
        Uri.parse('${dotenv.env['API_URL']}media?model_type=Ticket&model_id=$ticketId&collection_name=closed'),
        headers: {
          'Content-Type': 'application/json',
          "Accept": "application/json",
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body)['data'];
        List<String> imagePaths =
            data.map((item) => ImageData.fromJson(item)).map((imgData) => imgData.originalUrl).toList();
        setInitialImages(imagePaths);
      } else {
        print('Error fetching closed ticket images: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading closed ticket images: $e');
    }
  }
}
