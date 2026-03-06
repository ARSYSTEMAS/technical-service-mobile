### Guía rápida: implementación Flutter (FCM) y pruebas manuales (Tinker)

#### Objetivo
- Activar notificaciones push reales con FCM en la app Flutter y probar extremo a extremo contra el backend de este proyecto.
- Cubrir login/logout/refresh del token de dispositivo y navegación desde la notificación.

---

### 1) Flutter: dependencias y setup de proyecto
- pubspec.yaml:
```yaml
dependencies:
  firebase_core: ^3.4.0
  firebase_messaging: ^15.1.3
  flutter_local_notifications: ^17.2.1 # (recomendado para mostrar en foreground)
```

- Android:
  - Colocar `google-services.json` en `android/app/`.
  - `android/build.gradle` (root):
    ```gradle
    buildscript {
      dependencies {
        classpath 'com.google.gms:google-services:4.4.2'
      }
    }
    ```
  - `android/app/build.gradle`:
    ```gradle
    apply plugin: 'com.google.gms.google-services'
    ```
  - Permisos y canal (Android 13+ requiere permiso de notificación): `android/app/src/main/AndroidManifest.xml`
    ```xml
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <application>
      <!-- Configura canales si usas flutter_local_notifications -->
    </application>
    ```

- iOS:
  - Colocar `GoogleService-Info.plist` en `ios/Runner/`.
  - `ios/Runner/AppDelegate.swift`/`Info.plist`: habilitar notificaciones remotas, background modes ("remote-notification" si usas background handler).

---

### 2) Inicialización y handlers en Flutter
- main.dart:
```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:io';

// Handler de mensajes en background (debe ser top-level)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Opcional: log o pre-procesamiento
}

final FlutterLocalNotificationsPlugin fln = FlutterLocalNotificationsPlugin();

Future<void> initLocalNotifications() async {
  const AndroidInitializationSettings androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const DarwinInitializationSettings iosInit = DarwinInitializationSettings();
  const InitializationSettings initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
  await fln.initialize(initSettings);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // iOS: solicitar permisos
  final fm = FirebaseMessaging.instance;
  if (Platform.isIOS) {
    await fm.requestPermission(
      alert: true, badge: true, sound: true, provisional: false,
    );
  }

  await initLocalNotifications();

  runApp(const MyApp());
}

void setupForegroundMessaging() {
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    // Si quieres mostrar una notificación en foreground
    final notif = message.notification;
    if (notif != null) {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'default_channel', 'General', importance: Importance.max, priority: Priority.high,
      );
      const NotificationDetails details = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());
      await fln.show(0, notif.title, notif.body, details, payload: message.data.toString());
    }
  });

  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    // Navegar según los datos
    final data = message.data;
    final ticketId = data['ticket_id'];
    final partRequestId = data['part_request_id'];
    // TODO: implementar navegación a pantalla correspondiente
  });
}
```

- Obtener y enviar el token al backend (login):
```dart
Future<void> loginAndRegisterDeviceToken(String email, String password, String baseUrl) async {
  final token = await FirebaseMessaging.instance.getToken();
  final platform = Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web');

  final res = await http.post(
    Uri.parse('$baseUrl/api/v1/login'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': email,
      'password': password,
      'device': {
        'token': token,
        'platform': platform,
      }
    }),
  );
  // Persistir bearer token (Sanctum) que devuelve el backend
}
```

- Manejar rotación del token (onTokenRefresh → refresh endpoint):
```dart
void setupTokenRefresh(String baseUrl, String bearer) {
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
    // oldToken: si lo tienes guardado localmente, envíalo; si no, puede ir null
    final oldToken = await getStoredFcmToken();
    final platform = Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web');

    await http.post(
      Uri.parse('$baseUrl/api/v1/device-tokens/refresh'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $bearer',
      },
      body: jsonEncode({
        'device': {
          'new_token': newToken,
          'old_token': oldToken,
          'platform': platform,
        }
      }),
    );

    await storeFcmToken(newToken);
  });
}
```

- Logout (eliminar token en backend):
```dart
Future<void> logoutAndUnregisterDevice(String baseUrl, String bearer) async {
  final token = await FirebaseMessaging.instance.getToken();
  await http.post(
    Uri.parse('$baseUrl/api/v1/logout'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $bearer',
    },
    body: jsonEncode({
      'device': { 'token': token }
    }),
  );
}
```

---

### 3) Payload esperado desde el backend
- notification:
  - title: string (ej. "Nueva asignación de ticket")
  - body: string (ej. "Tienes una nueva asignación de ticket")
- data:
  - `ticket_id`: ID del ticket (si aplica)
  - `part_request_id`: ID de la solicitud de repuesto (si aplica)
- En Flutter, usa `message.data['ticket_id']`/`['part_request_id']` para navegar.

---

### 4) Pruebas reales desde Flutter
- Pasos mínimos:
  1. Instalar app con FCM integrado y permisos concedidos.
  2. Hacer login (envía `device.token` y `device.platform` al backend).
  3. Provocar un evento real (asignación de ticket o cambio de estatus de repuesto) o enviar una prueba manual desde Tinker.
  4. Verificar recepción (foreground con `flutter_local_notifications`, background/suspendido con notificación del sistema). Probar tap para navegar.
  5. Rotar token simulando reinstalación/limpieza de datos y verificar `refresh`.
  6. Logout y confirmar eliminación del token.

---

### 5) Tinkers para pruebas manuales (backend)
Asegúrate:
- `.env` tiene `FCM_ENABLED=true`.
- Existe al menos un `Technical` con `device_tokens` registrados (via login del cliente o manualmente).

- Abrir Tinker:
```bash
php artisan tinker
```

- Enviar push directo a un token crudo:
```php
app(\App\Services\FcmPushService::class)->sendToTokens([
    'FCM_TOKEN_AQUI',
], 'Prueba FCM', 'Mensaje de prueba', [
    'ticket_id' => 123,
]);
```

- Enviar push al técnico por ID (usando tokens guardados):
```php
$tech = \App\Models\Technical::find(TECNICO_ID);
$tokens = $tech->deviceTokens()->pluck('token')->all();
app(\App\Services\FcmPushService::class)->sendToTokens($tokens, 'Prueba FCM', 'Hola desde backend', [
    'ticket_id' => 123,
]);
```

- Crear/actualizar manualmente un `device_token` para pruebas:
```php
$tech = \App\Models\Technical::first();
$tech->deviceTokens()->updateOrCreate([
    'token' => 'FCM_TOKEN_AQUI',
], [
    'platform' => 'android',
    'last_seen_at' => now(),
]);
```

- Probar el Job de repuestos con última `PartRequest` (si existe):
```php
$pr = \App\Models\PartRequest::latest()->first();
(new \App\Jobs\PartRequestChangeStatusNotification($pr))->handle();
```

- Ver tokens inválidos eliminados automáticamente (simular token obsoleto y reintentar envío, verificar que se borra de `device_tokens`).

---

### 6) Endpoints de backend relevantes (resumen)
- `POST /api/v1/login`
  - body: `{ email, password, device: { token, platform } }`
- `POST /api/v1/logout` (Bearer requerido)
  - body: `{ device: { token } }`
- `POST /api/v1/device-tokens/refresh` (Bearer requerido)
  - body: `{ device: { new_token, old_token?, platform? } }`
- `GET /api/v1/notifications` (Bearer requerido)
  - Lista paginada de notificaciones en BD (fallback).

---

### 7) Checklist para QA
- [ ] Android: foreground, background, app terminada (tap navega correctamente)
- [ ] iOS: permisos solicitados, foreground con local notification, background/terminada (tap navega)
- [ ] login guarda token y plataforma; logout elimina token.
- [ ] onTokenRefresh llama al endpoint de refresh y el nuevo token recibe push.
- [ ] Tokens inválidos se eliminan automáticamente en fallos FCM.
- [ ] FCM habilitado/deshabilitado por flag `FCM_ENABLED`.
