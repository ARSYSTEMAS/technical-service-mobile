import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:location/location.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  final Location _location = Location();
  StreamSubscription<LocationData>? _locationSubscription;
  bool _isServiceRunning = false;

  // Stream controller for location changes
  final _locationController = StreamController<LocationData>.broadcast();
  Stream<LocationData> get onLocationChanged => _locationController.stream;

  // Initialize location service
  Future<bool> initialize() async {
    debugPrint('=== LocationService: Starting initialization ===');
    if (_isServiceRunning) {
      debugPrint('=== LocationService: Service already running ===');
      return true;
    }

    bool serviceEnabled;
    PermissionStatus permissionGranted;

    // Check if location service is enabled
    debugPrint(
        '=== LocationService: Checking if location service is enabled ===');
    serviceEnabled = await _location.serviceEnabled();
    debugPrint(
        '=== LocationService: Location service enabled: $serviceEnabled ===');

    if (!serviceEnabled) {
      debugPrint(
          '=== LocationService: Requesting to enable location service ===');
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) {
        debugPrint(
            '=== LocationService: Location service could not be enabled ===');
        return false;
      }
    }

    // Check location permission
    debugPrint('=== LocationService: Checking location permission ===');
    permissionGranted = await _location.hasPermission();
    debugPrint(
        '=== LocationService: Current permission status: $permissionGranted ===');

    if (permissionGranted == PermissionStatus.denied) {
      debugPrint('=== LocationService: Requesting location permission ===');
      permissionGranted = await _location.requestPermission();
      debugPrint(
          '=== LocationService: New permission status: $permissionGranted ===');
      if (permissionGranted != PermissionStatus.granted) {
        debugPrint('=== LocationService: Location permission denied ===');
        return false;
      }
    }

    // Configure location settings
    debugPrint('=== LocationService: Configuring location settings ===');
    await _location.changeSettings(
      accuracy: LocationAccuracy.high,
      interval: 5000, // 5 seconds
      distanceFilter: 5, // 5 meters
    );
    debugPrint('=== LocationService: Location settings configured ===');

    // Set up the location stream
    debugPrint('=== LocationService: Setting up location stream ===');
    try {
      // Cancel any existing subscription
      if (_locationSubscription != null) {
        debugPrint('=== LocationService: Cancelling existing subscription ===');
        await _locationSubscription!.cancel();
        _locationSubscription = null;
      }

      // Test if we can get a single location first
      debugPrint('=== LocationService: Testing location access ===');
      final testLocation = await _location.getLocation();
      debugPrint(
          '=== LocationService: Test location received - Lat: ${testLocation.latitude}, Lng: ${testLocation.longitude} ===');

      // Set up the location stream
      debugPrint('=== LocationService: Creating location stream ===');
      _locationSubscription = _location.onLocationChanged.listen(
        (LocationData currentLocation) {
          debugPrint(
              '=== LocationService: Received location update from stream ===');
          debugPrint(
              '=== LocationService: New location - Lat: ${currentLocation.latitude}, Lng: ${currentLocation.longitude} ===');
          _handleLocationUpdate(currentLocation);
          _locationController.add(currentLocation);
        },
        onError: (error) {
          debugPrint(
              '=== LocationService: Error in location stream: $error ===');
          debugPrint(
              '=== LocationService: Stack trace: ${StackTrace.current} ===');
        },
        cancelOnError: false,
      );
      debugPrint(
          '=== LocationService: Location stream set up successfully ===');

      _isServiceRunning = true;
      debugPrint(
          '=== LocationService: Initialization completed successfully ===');
      return true;
    } catch (e) {
      debugPrint(
          '=== LocationService: Error setting up location stream: $e ===');
      debugPrint('=== LocationService: Stack trace: ${StackTrace.current} ===');
      return false;
    }
  }

  // Enable background mode
  Future<bool> enableBackgroundMode() async {
    try {
      bool backgroundEnabled =
          await _location.enableBackgroundMode(enable: true);
      if (backgroundEnabled) {
        debugPrint('Background mode enabled successfully');
      } else {
        debugPrint('Failed to enable background mode');
      }
      return backgroundEnabled;
    } catch (e) {
      debugPrint('Error enabling background mode: $e');
      return false;
    }
  }

  // Start location tracking
  Future<bool> startLocationTracking() async {
    debugPrint('=== LocationService: Starting location tracking ===');
    if (!await initialize()) {
      debugPrint('=== LocationService: Failed to initialize ===');
      return false;
    }

    // Enable background mode
    debugPrint('=== LocationService: Enabling background mode ===');
    bool backgroundEnabled = await enableBackgroundMode();
    debugPrint(
        '=== LocationService: Background mode enabled: $backgroundEnabled ===');

    // Store tracking state
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_tracking_location', true);
    debugPrint('=== LocationService: Tracking state stored ===');

    // Start listening to location changes
    debugPrint('=== LocationService: Setting up location change listener ===');
    try {
      // Cancel any existing subscription
      if (_locationSubscription != null) {
        debugPrint('=== LocationService: Cancelling existing subscription ===');
        await _locationSubscription!.cancel();
        _locationSubscription = null;
      }

      // Configure location settings for more frequent updates
      debugPrint(
          '=== LocationService: Configuring location settings for tracking ===');
      await _location.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: 5000, // 5 seconds
        distanceFilter: 5, // 5 meters
      );
      debugPrint(
          '=== LocationService: Location settings configured for tracking ===');

      // Test if we can get a single location first
      debugPrint('=== LocationService: Testing location access ===');
      final testLocation = await _location.getLocation();
      debugPrint(
          '=== LocationService: Test location received - Lat: ${testLocation.latitude}, Lng: ${testLocation.longitude} ===');

      // Set up the location stream
      debugPrint('=== LocationService: Creating location stream ===');
      _locationSubscription = _location.onLocationChanged.listen(
        (LocationData currentLocation) {
          debugPrint(
              '=== LocationService: Received location update from stream ===');
          debugPrint(
              '=== LocationService: New location - Lat: ${currentLocation.latitude}, Lng: ${currentLocation.longitude} ===');
          _handleLocationUpdate(currentLocation);
          _locationController.add(currentLocation);
        },
        onError: (error) {
          debugPrint(
              '=== LocationService: Error in location stream: $error ===');
          debugPrint(
              '=== LocationService: Stack trace: ${StackTrace.current} ===');
        },
        cancelOnError: false,
      );
      debugPrint(
          '=== LocationService: Location stream set up successfully ===');

      // Get initial location and handle it
      debugPrint('=== LocationService: Getting initial location ===');
      final initialLocation = await _location.getLocation();
      debugPrint(
          '=== LocationService: Initial location received - Lat: ${initialLocation.latitude}, Lng: ${initialLocation.longitude} ===');
      await _handleLocationUpdate(initialLocation);

      debugPrint(
          '=== LocationService: Location tracking started successfully ===');
      return true;
    } catch (e) {
      debugPrint(
          '=== LocationService: Error setting up location tracking: $e ===');
      debugPrint('=== LocationService: Stack trace: ${StackTrace.current} ===');
      return false;
    }
  }

  // Stop location tracking
  Future<void> stopLocationTracking() async {
    if (_locationSubscription != null) {
      await _locationSubscription!.cancel();
      _locationSubscription = null;
    }

    // Disable background mode
    await _location.enableBackgroundMode(enable: false);

    // Update tracking state
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_tracking_location', false);

    _isServiceRunning = false;
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _locationController.close();
  }

  // Check if location tracking is active
  Future<bool> isLocationTrackingActive() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_tracking_location') ?? false;
  }

  // Handle location updates
  Future<void> _handleLocationUpdate(LocationData locationData) async {
    debugPrint('=== LocationService: _handleLocationUpdate called ===');
    debugPrint(
        '=== LocationService: Received location data: $locationData ===');

    if (locationData.latitude == null || locationData.longitude == null) {
      debugPrint(
          '=== LocationService: Invalid location data - missing coordinates ===');
      return;
    }

    final double latitude = locationData.latitude!;
    final double longitude = locationData.longitude!;
    debugPrint(
        '=== LocationService: Processing coordinates - Lat: $latitude, Lng: $longitude ===');

    try {
      // Save the location to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('last_latitude', latitude);
      await prefs.setDouble('last_longitude', longitude);
      debugPrint(
          '=== LocationService: Location saved to SharedPreferences ===');

      // Send location to Laravel API
      debugPrint('=== LocationService: Calling _sendLocationToApi ===');
      await _sendLocationToApi(latitude, longitude);
      debugPrint('=== LocationService: _sendLocationToApi completed ===');
    } catch (e) {
      debugPrint('=== LocationService: Error in _handleLocationUpdate: $e ===');
      debugPrint('=== LocationService: Stack trace: ${StackTrace.current} ===');
    }
  }

  // Send location data to Laravel API
  Future<void> _sendLocationToApi(double latitude, double longitude) async {
    debugPrint('=== LocationService: Preparing to send location to API ===');
    debugPrint(
        '=== LocationService: Coordinates - Lat: $latitude, Lng: $longitude ===');

    final apiUrl = dotenv.env['API_URL'];
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (apiUrl != null && apiUrl.isNotEmpty && token != null) {
      debugPrint(
          '=== LocationService: Sending location to $apiUrl/location ===');
      debugPrint(
          '=== LocationService: Token available: ${token.substring(0, 10)}... ===');

      final requestBody = {
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': DateTime.now().toIso8601String(),
      };
      debugPrint('=== LocationService: Request body: $requestBody ===');

      try {
        debugPrint('=== LocationService: Sending POST request... ===');
        final response = await http.post(
          Uri.parse(
              apiUrl.endsWith('/') ? '${apiUrl}location' : '$apiUrl/location'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(requestBody),
        );

        debugPrint(
            '=== LocationService: Response status code: ${response.statusCode} ===');
        debugPrint('=== LocationService: Response body: ${response.body} ===');

        if (response.statusCode == 200) {
          debugPrint(
              '=== LocationService: Location sent to server successfully ===');
        } else {
          debugPrint(
              '=== LocationService: Error sending location to server: ${response.statusCode} - ${response.body} ===');
        }
      } catch (e) {
        debugPrint(
            '=== LocationService: Exception sending location to server: $e ===');
        debugPrint(
            '=== LocationService: Stack trace: ${StackTrace.current} ===');
      }
    } else {
      debugPrint(
          '=== LocationService: Cannot send location - Missing API_URL or token ===');
      if (apiUrl == null || apiUrl.isEmpty) {
        debugPrint('=== LocationService: API_URL is missing or empty ===');
      }
      if (token == null) {
        debugPrint('=== LocationService: Token is missing ===');
      }
    }
  }

  // Get the last known location
  Future<LocationData?> getLastKnownLocation() async {
    try {
      return await _location.getLocation();
    } catch (e) {
      debugPrint('Error getting last known location: $e');
      return null;
    }
  }
}
