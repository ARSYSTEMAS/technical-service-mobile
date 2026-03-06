import 'package:flutter/material.dart';
import 'package:tsmobile/features/auth/router/router_auth.dart';
import 'package:tsmobile/features/main/router/main_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/features/auth/screens/login_screen.dart';

class RouterApp {
  static Future<String> getInitialRoute() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    // Aquí podrías añadir lógica adicional para validar el token si es necesario
    if (token != null) {
      return 'home-tabs-route'; // Redirigir al home si el token es válido
    } else {
      return LoginScreen.route; // Redirigir al login si no hay token
    }
  }

  static Map<String, Widget Function(BuildContext)> getRoutes() {
    Map<String, Widget Function(BuildContext)> routes = {};

    routes.addAll(AuthRouter.getRoutes());
    routes.addAll(MainRouter.getRoutes());

    return routes;
  }
}
