import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:tsmobile/services/platform_location_service.dart';

class BackgroundLocationService {
  static const String _isolateName = 'locationIsolate';
  static const String _lastLatKey = 'last_latitude';
  static const String _lastLngKey = 'last_longitude';
  static const String _isTrackingKey = 'is_tracking_location';

  static ReceivePort? _receivePort;
  static Isolate? _isolate;
  static Timer? _locationTimer;
  static bool _isServiceRunning = false;

  // Initialize the background location service
  static Future<void> initialize() async {
    debugPrint('=== BackgroundLocationService: Starting initialization ===');
    if (_isServiceRunning) {
      debugPrint(
          '=== BackgroundLocationService: Service is already running, skipping initialization ===');
      return;
    }

    try {
      debugPrint('=== BackgroundLocationService: Creating ReceivePort ===');
      _receivePort = ReceivePort();
      debugPrint(
          '=== BackgroundLocationService: ReceivePort created successfully ===');

      debugPrint(
          '=== BackgroundLocationService: Registering port with name: $_isolateName ===');
      IsolateNameServer.registerPortWithName(
        _receivePort!.sendPort,
        _isolateName,
      );
      debugPrint(
          '=== BackgroundLocationService: Port registered successfully ===');

      debugPrint(
          '=== BackgroundLocationService: Setting up message listener ===');
      _receivePort!.listen((dynamic message) {
        debugPrint(
            '=== BackgroundLocationService: Received message in main isolate: $message ===');
        if (message is Map<String, dynamic>) {
          _handleLocationUpdate(message);
        } else {
          debugPrint(
              '=== BackgroundLocationService: Received unexpected message type: ${message.runtimeType} ===');
        }
      });
      debugPrint(
          '=== BackgroundLocationService: Message listener set up successfully ===');

      _isServiceRunning = true;
      debugPrint(
          '=== BackgroundLocationService: Initialization completed successfully ===');
    } catch (e) {
      debugPrint(
          '=== BackgroundLocationService: Error during initialization: $e ===');
      debugPrint(
          '=== BackgroundLocationService: Stack trace: ${StackTrace.current} ===');
      _isServiceRunning = false;
    }
  }

  // Start tracking location in the background
  static Future<bool> startLocationTracking() async {
    debugPrint('=== BackgroundLocationService: Starting location tracking ===');

    if (!await _checkAndRequestPermissions()) {
      debugPrint(
          '=== BackgroundLocationService: Location permissions not granted ===');
      return false;
    }

    debugPrint('=== BackgroundLocationService: Initializing service ===');
    await initialize();
    debugPrint('=== BackgroundLocationService: Service initialized ===');

    // Store tracking state
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isTrackingKey, true);
    debugPrint('=== BackgroundLocationService: Tracking state stored ===');

    // Start the native foreground service on Android
    debugPrint(
        '=== BackgroundLocationService: Starting platform location service ===');
    await PlatformLocationService.startLocationService();
    debugPrint(
        '=== BackgroundLocationService: Platform location service started ===');

    // Start the isolate if it's not already running
    if (_isolate == null) {
      debugPrint('=== BackgroundLocationService: Creating new isolate ===');
      _isolate = await Isolate.spawn(
        _isolateLocationTracking,
        _receivePort!.sendPort,
      );
      debugPrint(
          '=== BackgroundLocationService: Isolate created successfully ===');
    } else {
      debugPrint('=== BackgroundLocationService: Isolate already exists ===');
    }

    debugPrint(
        '=== BackgroundLocationService: Location tracking started successfully ===');
    return true;
  }

  // Stop tracking location
  static Future<void> stopLocationTracking() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isTrackingKey, false);

    // Stop the native foreground service on Android
    await PlatformLocationService.stopLocationService();

    if (_locationTimer != null) {
      _locationTimer!.cancel();
      _locationTimer = null;
    }

    if (_isolate != null) {
      _isolate!.kill(priority: Isolate.immediate);
      _isolate = null;
    }

    if (_receivePort != null) {
      _receivePort!.close();
      _receivePort = null;
    }

    IsolateNameServer.removePortNameMapping(_isolateName);
    _isServiceRunning = false;
  }

  // Check if location tracking is active
  static Future<bool> isLocationTrackingActive() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isTrackingKey) ?? false;
  }

  // Get the last known location
  static Future<Position?> getLastKnownLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final double? lat = prefs.getDouble(_lastLatKey);
    final double? lng = prefs.getDouble(_lastLngKey);

    if (lat != null && lng != null) {
      return Position(
        latitude: lat,
        longitude: lng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );
    }

    return null;
  }

  // Check and request location permissions
  static Future<bool> _checkAndRequestPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // Permissions are denied
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Permissions are permanently denied
      return false;
    }

    // Request background permission on Android
    if (permission == LocationPermission.whileInUse) {
      permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.always) {
        // Background permission not granted
        return false;
      }
    }

    return true;
  }

  // Handle location updates
  static Future<void> _handleLocationUpdate(
      Map<String, dynamic> locationData) async {
    debugPrint('_handleLocationUpdate called with data: $locationData');
    try {
      final double latitude = locationData['latitude'];
      final double longitude = locationData['longitude'];
      debugPrint(
          'Parsed coordinates - Latitude: $latitude, Longitude: $longitude');

      // Save the location to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_lastLatKey, latitude);
      await prefs.setDouble(_lastLngKey, longitude);
      debugPrint('Location saved to SharedPreferences');

      // Send location to server if API_URL is available
      final apiUrl = dotenv.env['API_URL'];
      final token = prefs.getString('token');

      if (apiUrl != null && apiUrl.isNotEmpty && token != null) {
        debugPrint(
            'Attempting to send location to server at: $apiUrl/location');
        try {
          final response = await http.post(
            Uri.parse('$apiUrl' 'location'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'latitude': latitude,
              'longitude': longitude,
              'timestamp': DateTime.now().toIso8601String(),
            }),
          );

          if (response.statusCode == 200) {
            debugPrint('Location sent to server successfully');
          } else {
            debugPrint(
                'Error sending location to server: ${response.statusCode} - ${response.body}');
          }
        } catch (e) {
          debugPrint('Error sending location to server: $e');
          debugPrint('Stack trace: ${StackTrace.current}');
        }
      } else {
        debugPrint('Cannot send location to server - Missing API_URL or token');
        if (apiUrl == null || apiUrl.isEmpty) {
          debugPrint('API_URL is missing or empty');
        }
        if (token == null) {
          debugPrint('Token is missing');
        }
      }
    } catch (e) {
      debugPrint('Error in _handleLocationUpdate: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
    }
  }

  // Isolate function for tracking location
  static Future<void> _isolateLocationTracking(SendPort sendPort) async {
    debugPrint('Starting _isolateLocationTracking');
    final ReceivePort isolateReceivePort = ReceivePort();
    sendPort.send(isolateReceivePort.sendPort);
    debugPrint('SendPort sent to main isolate');

    // Set up a timer to get location periodically
    _locationTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      debugPrint('Location timer triggered');
      try {
        // Check if tracking is still active
        final prefs = await SharedPreferences.getInstance();
        final isTracking = prefs.getBool(_isTrackingKey) ?? false;
        debugPrint('Location tracking status: $isTracking');

        if (!isTracking) {
          debugPrint('Location tracking is not active, cancelling timer');
          timer.cancel();
          return;
        }

        // Get current position
        debugPrint('Requesting current position from Geolocator');
        final Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        debugPrint(
            'Position received - Lat: ${position.latitude}, Lng: ${position.longitude}');

        // Send location data back to the main isolate
        final SendPort? uiSendPort =
            IsolateNameServer.lookupPortByName(_isolateName);
        if (uiSendPort != null) {
          debugPrint('Sending location data to main isolate');
          uiSendPort.send({
            'latitude': position.latitude,
            'longitude': position.longitude,
          });
        } else {
          debugPrint('Error: Could not find SendPort for main isolate');
        }
      } catch (e) {
        debugPrint('Error in background location tracking: $e');
        debugPrint('Stack trace: ${StackTrace.current}');
      }
    });
  }
}
