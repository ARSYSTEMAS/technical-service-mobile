import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/providers/geolocation_provider.dart';

class BackgroundLocationControl extends StatefulWidget {
  const BackgroundLocationControl({Key? key}) : super(key: key);

  @override
  State<BackgroundLocationControl> createState() =>
      _BackgroundLocationControlState();
}

class _BackgroundLocationControlState extends State<BackgroundLocationControl> {
  @override
  void initState() {
    super.initState();
    // Initialize the geolocation provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GeolocationProvider>(context, listen: false).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GeolocationProvider>(
      builder: (context, geoProvider, child) {
        final isTracking = geoProvider.isTrackingLocation;

        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Seguimiento de ubicación',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isTracking
                                ? 'Seguimiento de ubicación activo'
                                : 'Seguimiento de ubicación inactivo',
                            style: TextStyle(
                              color: isTracking ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isTracking
                                ? 'Su ubicación se está actualizando automáticamente'
                                : 'Active el seguimiento para actualizar su ubicación automáticamente',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isTracking,
                      activeColor: Theme.of(context).colorScheme.primary,
                      onChanged: (value) async {
                        if (value) {
                          await geoProvider.startLocationTracking();
                        } else {
                          await geoProvider.stopLocationTracking();
                        }
                      },
                    ),
                  ],
                ),
                if (isTracking) ...[
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'La aplicación actualizará su ubicación incluso cuando esté cerrada',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
