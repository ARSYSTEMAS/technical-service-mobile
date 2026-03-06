import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class GeolocationService {
  Future<String> getAddressFromCoordinates(
      double latitude, double longitude) async {
    try {
      final url =
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=$latitude&lon=$longitude&addressdetails=1';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent': 'TSMobile/1.0',
          'Accept-Language': 'es',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['address'] != null) {
          final address = data['address'];
          // Build address string with available fields
          final List<String> addressParts = [];

          if (address['road'] != null) addressParts.add(address['road']);
          if (address['house_number'] != null)
            addressParts.add(address['house_number']);
          if (address['suburb'] != null) addressParts.add(address['suburb']);
          if (address['city'] != null) addressParts.add(address['city']);
          if (address['state'] != null) addressParts.add(address['state']);
          if (address['country'] != null) addressParts.add(address['country']);

          if (addressParts.isNotEmpty) {
            return addressParts.join(', ');
          }
        }
        return 'No se encontró ninguna dirección para estas coordenadas';
      } else {
        debugPrint(
            'Error en geocodificación inversa: ${response.statusCode} - ${response.body}');
        return 'Error al obtener la dirección';
      }
    } catch (e) {
      debugPrint('Excepción en geocodificación inversa: $e');
      return 'Error al obtener la dirección';
    }
  }
}
