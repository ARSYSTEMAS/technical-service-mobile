import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:latlong2/latlong.dart' as ll;
import 'package:url_launcher/url_launcher.dart';
import 'package:tsmobile/widgets/maps/map_loader.dart';

// Helper class para crear botones de Google Maps
class GoogleMapsLauncher {
  static Future<void> openLocation(ll.LatLng location, {String? label}) async {
    final double lat = location.latitude;
    final double lng = location.longitude;

    // URLs para diferentes plataformas
    final String googleMapsUrl = label != null
        ? 'https://www.google.com/maps/search/?api=1&query=$lat,$lng&query_place_id=$label'
        : 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    final String androidUrl =
        'geo:$lat,$lng?q=$lat,$lng${label != null ? '($label)' : ''}';
    final String iosUrl = 'maps://?q=$lat,$lng';

    try {
      // Intentar abrir la app nativa primero
      if (await canLaunchUrl(Uri.parse(androidUrl))) {
        await launchUrl(Uri.parse(androidUrl),
            mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(Uri.parse(iosUrl))) {
        await launchUrl(Uri.parse(iosUrl),
            mode: LaunchMode.externalApplication);
      } else {
        // Fallback a la versión web
        await launchUrl(Uri.parse(googleMapsUrl),
            mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error abriendo Google Maps: $e');
      // Último recurso - abrir en navegador interno
      await launchUrl(Uri.parse(googleMapsUrl), mode: LaunchMode.inAppWebView);
    }
  }

  // Método para obtener direcciones entre dos puntos
  static Future<void> getDirections(
      ll.LatLng origin, ll.LatLng destination) async {
    final String url = 'https://www.google.com/maps/dir/?api=1&'
        'origin=${origin.latitude},${origin.longitude}&'
        'destination=${destination.latitude},${destination.longitude}&'
        'travelmode=driving';

    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error abriendo direcciones: $e');
    }
  }
}

class GoogleMapAdapter extends StatefulWidget {
  final ll.LatLng center;
  final double zoom;
  final bool interactive;
  final List<ll.LatLng> markers; // puntos a pintar como marcadores
  final List<ll.LatLng> polyline; // opcional: línea simple A->B
  final void Function(ll.LatLng)? onTap; // callback en tap
  final bool
      enableGoogleMapsRedirect; // nueva opción para habilitar redirección

  const GoogleMapAdapter({
    super.key,
    required this.center,
    required this.zoom,
    this.interactive = true,
    this.markers = const [],
    this.polyline = const [],
    this.onTap,
    this.enableGoogleMapsRedirect = false, // deshabilitado por defecto
  });

  @override
  State<GoogleMapAdapter> createState() => _GoogleMapAdapterState();
}

class _GoogleMapAdapterState extends State<GoogleMapAdapter> {
  gmap.GoogleMapController? _controller;
  bool _isMapLoading = true;

  gmap.LatLng _g(ll.LatLng p) => gmap.LatLng(p.latitude, p.longitude);

  Set<gmap.Marker> get _markers {
    // Variable de entorno para controlar redirección a Google Maps
    const bool enableMapsRedirect =
        bool.fromEnvironment('ENABLE_MAPS_REDIRECT', defaultValue: false);

    return widget.markers
        .asMap()
        .entries
        .map((e) => gmap.Marker(
              markerId: gmap.MarkerId('m${e.key}'),
              position: _g(e.value),
              icon: gmap.BitmapDescriptor.defaultMarkerWithHue(
                gmap.BitmapDescriptor.hueRed,
              ),
              // Añadir onTap al marker para redirección (solo si está habilitado globalmente)
              onTap: (enableMapsRedirect && widget.enableGoogleMapsRedirect)
                  ? () => GoogleMapsLauncher.openLocation(e.value)
                  : null,
            ))
        .toSet();
  }

  Set<gmap.Polyline> get _polylines => widget.polyline.isEmpty
      ? {}
      : {
          gmap.Polyline(
            polylineId: const gmap.PolylineId('route'),
            points: widget.polyline.map(_g).toList(),
            width: 4,
            color: Colors.blueAccent,
          )
        };

  @override
  void didUpdateWidget(covariant GoogleMapAdapter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller != null &&
        (oldWidget.center != widget.center || oldWidget.zoom != widget.zoom)) {
      _controller!.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(_g(widget.center), widget.zoom),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        gmap.GoogleMap(
          mapType: gmap.MapType.normal,
          initialCameraPosition: gmap.CameraPosition(
            target: _g(widget.center),
            zoom: widget.zoom,
          ),
          markers: _markers,
          polylines: _polylines,
          onMapCreated: (c) {
            _controller = c;
            // Usar Future.microtask en lugar de unawaited
            Future.microtask(() => _controller?.animateCamera(
                  gmap.CameraUpdate.newLatLngZoom(
                      _g(widget.center), widget.zoom),
                ));
            // Simular tiempo de carga del mapa
            Future.delayed(const Duration(milliseconds: 1500), () {
              if (mounted) {
                setState(() {
                  _isMapLoading = false;
                });
              }
            });
          },
          onTap: widget.onTap == null
              ? null
              : (pos) => widget.onTap!(ll.LatLng(pos.latitude, pos.longitude)),
          onLongPress: () {
            // Variable de entorno para controlar redirección a Google Maps
            const bool enableMapsRedirect = bool.fromEnvironment(
                'ENABLE_MAPS_REDIRECT',
                defaultValue: false);
            return (enableMapsRedirect && widget.enableGoogleMapsRedirect)
                ? (pos) => GoogleMapsLauncher.openLocation(
                    ll.LatLng(pos.latitude, pos.longitude))
                : null;
          }(),
          zoomGesturesEnabled: widget.interactive,
          scrollGesturesEnabled: widget.interactive,
          rotateGesturesEnabled: widget.interactive,
          tiltGesturesEnabled: widget.interactive,
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
          compassEnabled: false,
        ),
        // Loader overlay mientras se carga el mapa
        if (_isMapLoading)
          const MapLoader(
            message: 'Cargando mapa interactivo...',
            showMapIcon: true,
          ),
      ],
    );
  }
}
