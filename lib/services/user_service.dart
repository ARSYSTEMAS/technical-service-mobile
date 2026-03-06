import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/models/auth_model.dart';

class UserService {
  Future<User?> fetchUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('No se encontró el token de autenticación');
    }

    final String url =
        '${dotenv.env['API_URL']}user?ticketsCount=true&partRequestCount=true';
    print('Fetching user data from: $url'); // Debug log

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          "Accept": "application/json",
          'Authorization': 'Bearer $token',
        },
      );

      print('Response status code: ${response.statusCode}'); // Debug log
      print('Response body: ${response.body}'); // Debug log

      if (response.statusCode != 200) {
        throw Exception(
            'Error en la respuesta del servidor: ${response.statusCode}');
      }

      Map<String, dynamic> jsonResponse = jsonDecode(response.body);
      print('Decoded JSON response: $jsonResponse'); // Debug log

      if (jsonResponse['success'] != true) {
        throw Exception(
            'Error en la respuesta: ${jsonResponse['message'] ?? 'Error desconocido'}');
      }

      if (!jsonResponse.containsKey('data')) {
        throw Exception('No se encontraron datos del usuario en la respuesta');
      }

      print('User data before parsing: ${jsonResponse['data']}'); // Debug log
      final user = User.fromJson(jsonResponse['data']);
      print('Successfully created user object: $user'); // Debug log
      return user;
    } catch (e, stackTrace) {
      print('Error fetching user data: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<bool> fetchUserDataUpdate(Map<String, dynamic> data) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('No se encontró el token de autenticación');
    }

    final String url = '${dotenv.env['API_URL']}user';

    try {
      final response = await http.post(Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            "Accept": "application/json",
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(data));

      Map<String, dynamic> jsonResponse = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
            'Error en la respuesta del servidor: ${response.statusCode}');
      }

      if (jsonResponse['success'] == true) {
        Fluttertoast.showToast(
          msg: "Se han actualizado los datos exitosamente",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: Colors.green,
          textColor: Colors.white,
          fontSize: 16.0,
        );
        return true;
      } else {
        throw Exception(
            jsonResponse['message'] ?? 'Error al actualizar los datos');
      }
    } catch (e) {
      print('Error updating user data: $e');
      Fluttertoast.showToast(
        msg: e.toString(),
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.red,
        textColor: Colors.white,
        fontSize: 16.0,
      );
      rethrow;
    }
  }
}
