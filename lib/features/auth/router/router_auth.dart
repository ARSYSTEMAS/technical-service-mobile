import 'package:flutter/material.dart';
import 'package:tsmobile/features/auth/screens/login_screen.dart';
import 'package:tsmobile/features/auth/screens/register_screen.dart';

import '../screens/index.dart';

class AuthRouter {
  static Map<String, Widget Function(BuildContext)> getRoutes() {
    Map<String, Widget Function(BuildContext)> routes = {};

    routes.addAll({
      LoginScreen.route: (BuildContext context) => const LoginScreen(),
      RegisterScreen.route: (BuildContext context) => const RegisterScreen(),
    });

    return routes;
  }
}
