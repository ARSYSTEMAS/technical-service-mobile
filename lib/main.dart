import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:tsmobile/features/main/screens/splash_screen.dart';
import 'package:tsmobile/providers/geolocation_provider.dart';
import 'package:tsmobile/providers/image_provider_close_ticket.dart';
import 'package:tsmobile/providers/image_provider_diagnostic.dart';
import 'package:tsmobile/providers/image_provider_spare_parts.dart';
import 'package:tsmobile/providers/image_provider_new.dart';
import 'package:tsmobile/providers/image_provider_visit.dart';
import 'package:tsmobile/providers/provider_invoice_spare_parts.dart';
import 'package:tsmobile/providers/provider_technical_buy_spare_parts.dart';
import 'package:tsmobile/providers/message_provider.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/providers/user_provider.dart';
import 'package:tsmobile/providers/visit_provider.dart';
import 'package:tsmobile/routes/router_app.dart';
import 'package:tsmobile/services/notification_service_firebase.dart';
import 'package:tsmobile/theme/tema.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:tsmobile/config/firebase_options.dart';

final NotificationServiceFirebase notificationService =
    NotificationServiceFirebase();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Handling a background message: ${message.messageId}");
}

/// Determina el archivo .env a cargar según el flavor activo.
String _getEnvFileName() {
  const flavor = String.fromEnvironment('FLUTTER_APP_FLAVOR');
  switch (flavor) {
    case 'dev':
      return '.env.dev';
    case 'qa':
      return '.env.qa';
    case 'prod':
      return '.env.prod';
    default:
      // Fallback: intenta detectar con appFlavor, si no, usa .env
      return '.env';
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Detectar flavor y cargar el .env correspondiente
  final envFile = _getEnvFileName();
  await dotenv.load(fileName: envFile);
  debugPrint('🔧 Flavor activo: cargando $envFile');
  debugPrint('🔗 API_URL = ${dotenv.env['API_URL']}');

  // Initialize timezone data
  tz.initializeTimeZones();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // setup Background Firebase Messaging
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize notification service
  try {
    await notificationService.initializePushNotifications();
  } catch (e) {
    print('Failed to initialize notifications: $e');
  }

  final fcmToken = await FirebaseMessaging.instance.getToken();
  print('====================== FCM TOKEN ======================');
  print(fcmToken);

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MessageProvider()),
        ChangeNotifierProvider(create: (_) => GeolocationProvider()),
        ChangeNotifierProvider(create: (_) => TicketProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => VisitProvider()),
        ChangeNotifierProvider(create: (_) => ImageProviderDiagnostic()),
        ChangeNotifierProvider(create: (_) => ImageProviderSpareParts()),
        ChangeNotifierProvider(create: (_) => ImageProviderSparePartsNew()),
        ChangeNotifierProvider(create: (_) => ImageProviderTechnicalInvoice()),
        ChangeNotifierProvider(
            create: (_) => ImageProviderTechnicalBuySpareParts()),
        ChangeNotifierProvider(create: (_) => ImagesVisitProviderModel()),
        ChangeNotifierProvider(
            create: (_) => ImageProviderCloseTicketManagement()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDebugMode = dotenv.env['DEBUG'] == 'true';

    // Inicializar GeolocationProvider después de que la app arranque
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GeolocationProvider>().initialize();
    });

    return MaterialApp(
      debugShowCheckedModeBanner: isDebugMode,
      title: 'Servicio Técnico Daka',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: const SplashScreen(),
      routes: RouterApp.getRoutes(),
    );
  }
}
