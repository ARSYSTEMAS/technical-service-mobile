import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

/// PlatformLocationService handles platform-specific location service functionality.
/// This service is primarily used for Android to create a foreground service
/// that allows the app to continue tracking location even when in the background.
class PlatformLocationService {
  static const MethodChannel _channel = MethodChannel('com.tsmobile/location_service');

  /// Starts the native location service
  /// On Android, this creates a foreground service with a notification
  /// On iOS, this is a no-op as iOS handles background location differently
  static Future<bool> startLocationService() async {
    if (!Platform.isAndroid) {
      // iOS doesn't need a foreground service for background location
      return true;
    }

    try {
      final bool result = await _channel.invokeMethod('startLocationService');
      return result;
    } on PlatformException catch (e) {
      print('Error starting location service: ${e.message}');
      return false;
    }
  }

  /// Stops the native location service
  /// On Android, this stops the foreground service
  /// On iOS, this is a no-op
  static Future<bool> stopLocationService() async {
    if (!Platform.isAndroid) {
      // iOS doesn't have a foreground service to stop
      return true;
    }

    try {
      final bool result = await _channel.invokeMethod('stopLocationService');
      return result;
    } on PlatformException catch (e) {
      print('Error stopping location service: ${e.message}');
      return false;
    }
  }

  /// Checks if the native location service is running
  /// Returns true if the service is running, false otherwise
  static Future<bool> isLocationServiceRunning() async {
    if (!Platform.isAndroid) {
      // On iOS, we don't have a foreground service concept
      return false;
    }

    try {
      final bool result = await _channel.invokeMethod('isLocationServiceRunning');
      return result;
    } on PlatformException catch (e) {
      print('Error checking if location service is running: ${e.message}');
      return false;
    }
  }
}
