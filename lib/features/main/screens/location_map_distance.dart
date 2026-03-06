import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:tsmobile/widgets/maps/google_map_adapter.dart';

class LocationMapDistance extends StatefulWidget {
  final LatLng? initialCoordinates;
  final LatLng? destinationCoordinates;

  LocationMapDistance({this.initialCoordinates, this.destinationCoordinates});

  @override
  _LocationMapDistanceState createState() => _LocationMapDistanceState();
}

class _LocationMapDistanceState extends State<LocationMapDistance> {
  Location location = Location();
  LocationData? _locationData;
  double _zoomLevel = 16.0;
  LatLng _selectedLocation = const LatLng(0.0, 0.0);
  double? distanceToDestination;

  @override
  void initState() {
    super.initState();
    if (widget.initialCoordinates != null) {
      _selectedLocation = widget.initialCoordinates!;
    } else {
      _fetchLocation();
    }

    if (widget.destinationCoordinates != null) {
      _calculateDistance();
    }
  }

  Future<void> _fetchLocation() async {
    bool _serviceEnabled;
    PermissionStatus _permissionGranted;

    _serviceEnabled = await location.serviceEnabled();
    if (!_serviceEnabled) {
      _serviceEnabled = await location.requestService();
      if (!_serviceEnabled) {
        return;
      }
    }

    _permissionGranted = await location.hasPermission();
    if (_permissionGranted != PermissionStatus.granted) {
      _permissionGranted = await location.requestPermission();
      if (_permissionGranted != PermissionStatus.granted) {
        return;
      }
    }

    _locationData = await location.getLocation();

    if (_locationData != null && mounted) {
      setState(() {
        _selectedLocation =
            LatLng(_locationData!.latitude!, _locationData!.longitude!);
        _calculateDistance();
      });
    }
  }

  void _updateLocationMarker() {
    // mapController.move(_selectedLocation, _zoomLevel); // This line was removed
  }

  void _saveLocation() {
    log('Ubicación guardada: $_selectedLocation');
    Fluttertoast.showToast(
        msg: "Ubicación actualizada con éxito",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.blue,
        textColor: Colors.white,
        fontSize: 16.0);
  }

  void _calculateDistance() {
    if (widget.destinationCoordinates != null) {
      final Distance distance = Distance();
      distanceToDestination = distance.as(
        LengthUnit.Kilometer,
        _selectedLocation,
        widget.destinationCoordinates!,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        child: Container(
          width: double.infinity,
          height: 350,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    if (_locationData != null ||
                        widget.initialCoordinates != null)
                      GoogleMapAdapter(
                        center: _selectedLocation,
                        zoom: 15.0,
                        interactive: true,
                        markers: [
                          _selectedLocation,
                          if (widget.destinationCoordinates != null)
                            widget.destinationCoordinates!,
                        ],
                        polyline: widget.destinationCoordinates == null
                            ? const []
                            : [
                                _selectedLocation,
                                widget.destinationCoordinates!
                              ],
                        enableGoogleMapsRedirect: true, // Habilitar redirección
                        onTap: (p) {
                          setState(() {
                            _selectedLocation = p;
                            _calculateDistance();
                          });
                          _updateLocationMarker();
                        },
                      )
                    else
                      const Center(
                        child: CircularProgressIndicator(),
                      ),
                    Positioned(
                      right: 10,
                      top: 50,
                      child: Column(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.zoom_in),
                            color: Colors.black,
                            onPressed: () {
                              setState(() {
                                _zoomLevel++;
                                _updateLocationMarker();
                              });
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.zoom_out),
                            color: Colors.black,
                            onPressed: () {
                              setState(() {
                                _zoomLevel--;
                                _updateLocationMarker();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (distanceToDestination != null)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    'Distancia a destino: ${distanceToDestination!.toStringAsFixed(2)} km',
                    style: TextStyle(color: Colors.blue),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextButton.icon(
                  onPressed: _saveLocation,
                  icon: Icon(Icons.save, color: Colors.blue),
                  label: Text('Guardar Ubicación',
                      style: TextStyle(color: Colors.blue)),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.blue,
                    side: BorderSide(color: Colors.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
