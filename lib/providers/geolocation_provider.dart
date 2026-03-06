import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tsmobile/services/map_coordinates.dart';
import 'package:tsmobile/services/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:location/location.dart' as location_pkg;

class GeolocationProvider with ChangeNotifier {
  final GeolocationService _coordinateService = GeolocationService();
  final LocationService _locationService = LocationService();
  String _coordinateString = '';
  Position? _currentPosition;
  location_pkg.LocationData? _locationData;
  bool _isTrackingLocation = false;
  StreamSubscription<location_pkg.LocationData>? _locationSubscription;

  String get coordinates => _coordinateString;
  Position? get currentPosition => _currentPosition;
  location_pkg.LocationData? get locationData => _locationData;
  bool get isTrackingLocation => _isTrackingLocation;

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  // Initialize provider and check if tracking is already active
  Future<void> initialize() async {
    debugPrint('=== GeolocationProvider: Initializing provider ===');

    // Initialize the location service first
    debugPrint('=== GeolocationProvider: Initializing LocationService ===');
    final locationServiceInitialized = await _locationService.initialize();
    debugPrint(
        '=== GeolocationProvider: LocationService initialized: $locationServiceInitialized ===');

    if (!locationServiceInitialized) {
      debugPrint(
          '=== GeolocationProvider: Failed to initialize LocationService ===');
      return;
    }

    final bool isTrackingActive =
        await _locationService.isLocationTrackingActive();
    _isTrackingLocation = isTrackingActive;
    debugPrint(
        '=== GeolocationProvider: Tracking status: $_isTrackingLocation ===');

    // If tracking is not active, start it
    if (!_isTrackingLocation) {
      debugPrint('=== GeolocationProvider: Starting location tracking ===');
      final success = await startLocationTracking();
      debugPrint(
          '=== GeolocationProvider: Location tracking started: $success ===');
    }

    // Get the last known location
    debugPrint('=== GeolocationProvider: Getting last known location ===');
    _locationData = await _locationService.getLastKnownLocation();

    if (_locationData != null &&
        _locationData!.latitude != null &&
        _locationData!.longitude != null) {
      debugPrint(
          '=== GeolocationProvider: Got location - Lat: ${_locationData!.latitude}, Lng: ${_locationData!.longitude} ===');
      await getCoordinates(_locationData!.latitude!, _locationData!.longitude!);
    } else {
      debugPrint(
          '=== GeolocationProvider: No last known location available ===');
    }

    notifyListeners();
  }

  // Get current location
  Future<void> getCurrentLocation() async {
    debugPrint('=== GeolocationProvider: Getting current location ===');
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _currentPosition = position;
      debugPrint(
          '=== GeolocationProvider: Got position - Lat: ${position.latitude}, Lng: ${position.longitude} ===');
      await getCoordinates(position.latitude, position.longitude);

      // Notify listeners about the location change
      notifyListeners();
    } catch (e) {
      debugPrint(
          '=== GeolocationProvider: Error getting current location: $e ===');
    }
  }

  // Get address from coordinates
  Future<void> getCoordinates(double latitude, double longitude) async {
    debugPrint(
        '=== GeolocationProvider: Getting address for coordinates - Lat: $latitude, Lng: $longitude ===');
    _coordinateString =
        await _coordinateService.getAddressFromCoordinates(latitude, longitude);
    debugPrint('=== GeolocationProvider: Got address: $_coordinateString ===');
    notifyListeners();
  }

  // Start background location tracking
  Future<bool> startLocationTracking() async {
    debugPrint('=== GeolocationProvider: Starting location tracking ===');

    // Start the location service with background mode
    debugPrint('=== GeolocationProvider: Starting location service ===');
    final success = await _locationService.startLocationTracking();
    debugPrint(
        '=== GeolocationProvider: Location service started: $success ===');

    if (success) {
      _isTrackingLocation = true;
      debugPrint(
          '=== GeolocationProvider: Setting up location change listener ===');

      // Set up a listener for location updates
      _locationSubscription = _locationService.onLocationChanged.listen(
        (location_pkg.LocationData locationData) {
          debugPrint(
              '=== GeolocationProvider: Received location update from stream ===');
          if (locationData.latitude != null && locationData.longitude != null) {
            debugPrint(
                '=== GeolocationProvider: Processing location - Lat: ${locationData.latitude}, Lng: ${locationData.longitude} ===');
            _locationData = locationData;
            getCoordinates(locationData.latitude!, locationData.longitude!);
            notifyListeners();
          }
        },
        onError: (error) {
          debugPrint(
              '=== GeolocationProvider: Error in location stream: $error ===');
        },
        cancelOnError: false,
      );
      debugPrint(
          '=== GeolocationProvider: Location change listener set up successfully ===');

      notifyListeners();
    }
    return success;
  }

  // Stop background location tracking
  Future<void> stopLocationTracking() async {
    debugPrint('=== GeolocationProvider: Stopping location tracking ===');
    await _locationService.stopLocationTracking();
    _isTrackingLocation = false;
    _locationSubscription?.cancel();
    debugPrint('=== GeolocationProvider: Location tracking stopped ===');
    notifyListeners();
  }

  // Open location settings on the device
  Future<bool> openLocationSettings() async {
    debugPrint('=== GeolocationProvider: Opening location settings ===');
    try {
      final result = await Geolocator.openLocationSettings();
      debugPrint(
          '=== GeolocationProvider: Location settings opened: $result ===');
      return result;
    } catch (e) {
      debugPrint(
          '=== GeolocationProvider: Error opening location settings: $e ===');
      return false;
    }
  }
}
