import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthService {
  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final String? fcmToken = await FirebaseMessaging.instance.getToken();
    final String platform =
        Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web');

    final response = await _postRequest('login', {
      "email": email,
      "password": password,
      "device": {
        "token": fcmToken,
        "platform": platform,
      }
    });
    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      final String token = responseData['data']['token'];
      await saveToken(token);
      return responseData;
    } else {
      throw Exception('Failed to login: ${response.reasonPhrase}');
    }
  }

  Future<Map<String, dynamic>> register(String email, String password) async {
    final String? fcmToken = await FirebaseMessaging.instance.getToken();
    final String platform =
        Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web');

    final response = await _postRequest('register', {
      "email": email,
      "password": password,
      "device": {
        "token": fcmToken,
        "platform": platform,
      }
    });
    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      final String token = responseData['data']['token'];
      await saveToken(token);
      return responseData;
    } else {
      throw Exception('Failed to register: ${response.reasonPhrase}');
    }
  }

  Future<void> logout() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? bearer = prefs.getString('auth_token');
    if (bearer == null) return;

    final String? fcmToken = await FirebaseMessaging.instance.getToken();

    try {
      await http.post(
        Uri.parse('${dotenv.env['API_URL']}logout'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "Authorization": 'Bearer $bearer',
        },
        body: jsonEncode({
          'device': {
            'token': fcmToken,
          }
        }),
      );
    } catch (e) {
      // Swallow network errors here; UI will continue logout locally
    }
  }

  Future<void> refreshDeviceToken(String newToken, {String? oldToken}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? bearer = prefs.getString('auth_token');
    if (bearer == null) return;

    final String platform =
        Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web');

    await http.post(
      Uri.parse('${dotenv.env['API_URL']}device-tokens/refresh'),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "Authorization": 'Bearer $bearer',
      },
      body: jsonEncode({
        'device': {
          'new_token': newToken,
          'old_token': oldToken,
          'platform': platform,
        }
      }),
    );
  }

  Future<void> saveToken(String token) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<http.Response> _postRequest(
      String endpoint, Map<String, dynamic> body) async {
    try {
      final response = await http.post(
        Uri.parse('${dotenv.env['API_URL']}$endpoint'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(body),
      );
      return response;
    } catch (e) {
      throw Exception('Failed to make request: $e');
    }
  }
}
