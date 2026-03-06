import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/models/auth_model.dart';
import 'package:tsmobile/models/tickets_model.dart';
import 'package:tsmobile/services/service_ticket_service.dart';
import 'package:tsmobile/services/user_service.dart';

class UserProvider with ChangeNotifier {
  List<ServiceTicket> _tickets = [];
  User? _user;
  bool _isLoading = false;
  String? _error;
  final UserService _userService = UserService();

  List<ServiceTicket> get tickets => _tickets;
  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> obatinUserData() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final res = await _userService.fetchUserData();

      if (res == null) {
        throw Exception('No se pudo obtener los datos del usuario');
      }

      _user = res; // Use the user object directly from the service
      _error = null;
    } catch (e) {
      _error = 'Error al cargar los datos del usuario: $e';
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateUserData(Map<String, dynamic> data) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _userService.fetchUserDataUpdate(data);
      // Refresh user data after update
      await obatinUserData();
    } catch (e) {
      _error = 'Error al actualizar los datos del usuario: $e';
      notifyListeners();
    }
  }
}
