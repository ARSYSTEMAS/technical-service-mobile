import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/services/auth_service.dart';

class NotificationServiceFirebase {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  Future<void> initializePushNotifications() async {
    // Request permission for iOS and Web
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    print('User granted permission: ${settings.authorizationStatus}');

    // Get the device token
    String? token = await _firebaseMessaging.getToken();
    print('FCM Token: $token');
    await _storeFcmToken(token);
    // You might want to send this token to your backend server

    // Handle token refresh
    FirebaseMessaging.instance.onTokenRefresh.listen((String newToken) async {
      final String? oldToken = await _getStoredFcmToken();
      try {
        await AuthService().refreshDeviceToken(newToken, oldToken: oldToken);
      } catch (e) {
        print('Failed to refresh device token: $e');
      }
      await _storeFcmToken(newToken);
    });

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');

      if (message.notification != null) {
        print('Message also contained a notification: ${message.notification}');
        // Display the push notification as a local notification
      }
    });

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

    // Handle messages when the app is opened from a terminated state
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('Message opened app: ${message.notification}');
      // Navigate to a specific screen based on message data
      // Example: Navigator.pushNamed(context, '/message', arguments: message);
    });

    // Handle messages when the app is opened from a background state (iOS only)
    _firebaseMessaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        print('App opened from background (iOS): ${message.notification}');
        // Navigate to a specific screen based on message data
      }
    });
  }

  // Background message handler (must be top-level function)
  // for the @pragma annotation allow a the compiler take the funcion like top level function
  @pragma('vm:entry-point')
  static Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
    await Firebase
        .initializeApp(); // Ensure Firebase is initialized in background
    print("Handling a background message: ${message.messageId}");
    // You can perform background tasks here, like showing a local notification
    // Note: This requires the flutter_local_notifications plugin to be initialized in the background isolate
  }

  Future<void> _storeFcmToken(String? token) async {
    if (token == null) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('fcm_token', token);
  }

  Future<String?> _getStoredFcmToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('fcm_token');
  }
}
