import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/features/main/screens/location_card.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tsmobile/core/theme/tema.dart';
import 'package:tsmobile/widgets/maps/google_map_adapter.dart';
import 'package:tsmobile/widgets/maps/map_loader.dart';

class ClienteDetailCard extends StatelessWidget {
  final String address;
  final String phoneNumber;
  final String email;
  final String geolocation;
  final ValueChanged<String> onAddressChanged;
  final double longitude;
  final double latitude;

  ClienteDetailCard({
    required this.address,
    required this.phoneNumber,
    required this.email,
    required this.geolocation,
    required this.onAddressChanged,
    required this.longitude,
    required this.latitude,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      child: Card(
        color: Theme.of(context).cardColor,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Detalles del Cliente',
                style: AppStyle.txtPoppinsSemiBold18Black.copyWith(
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 16),
              _buildEditableDetailRow(context, 'Dirección:', address),
              _buildPhoneDetailRow(context, 'Teléfono:', phoneNumber),
              _buildDetailRowLarge(context, 'Correo:', email),
              _buildDetailRowLarge(context, 'Ubicación:', geolocation),
              Container(
                height: 200,
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: MapsDteail(
                  latitude: latitude,
                  longitude: longitude,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditableDetailRow(
      BuildContext context, String label, String value) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppStyle.txtPoppinsSemiBold16Black.copyWith(
                    color: isDarkMode
                        ? Theme.of(context).textTheme.titleMedium?.color
                        : Theme.of(context).textTheme.titleMedium?.color,
                  ),
                ),
                Text(
                  value,
                  style: AppStyle.txtPoppinsRegular14Black.copyWith(
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                ),
              ],
            ),
          ),
          /*IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue),
            onPressed: () => _editarDireccion(context),
          ),*/
        ],
      ),
    );
  }

  Widget _buildPhoneDetailRow(
      BuildContext context, String label, String value) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text('$label ',
              style: AppStyle.txtPoppinsSemiBold16Black.copyWith(
                color: isDarkMode
                    ? Theme.of(context).textTheme.titleMedium?.color
                    : Theme.of(context).textTheme.titleMedium?.color,
              )),
          Expanded(
              child: Text(value,
                  style: AppStyle.txtPoppinsRegular14Black.copyWith(
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ))),
          IconButton(
            icon:
                Icon(Icons.phone, color: Theme.of(context).colorScheme.primary),
            onPressed: () => _llamarTelefono(value),
          ),
          IconButton(
            icon: Icon(Icons.message,
                color: Theme.of(context).colorScheme.primary),
            onPressed: () => _enviarMensajeWhatsApp(value),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRowLarge(
      BuildContext context, String label, String value) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 100,
            child: Text(
              label,
              style: AppStyle.txtPoppinsBold14Black.copyWith(
                color: isDarkMode
                    ? Theme.of(context).textTheme.titleMedium?.color
                    : Theme.of(context).textTheme.titleMedium?.color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppStyle.txtPoppinsRegular14Black.copyWith(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 100,
            child: Text(
              label,
              style: AppStyle.txtPoppinsBold14Black.copyWith(
                color: isDarkMode
                    ? Theme.of(context).textTheme.titleMedium?.color
                    : Theme.of(context).textTheme.titleMedium?.color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppStyle.txtPoppinsRegular14Black.copyWith(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _llamarTelefono(String phoneNumber) async {
    // Clean the phone number by removing any non-digit characters
    String cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    // Ensure the number starts with + if it's an international number
    if (!cleanNumber.startsWith('+') && cleanNumber.length > 10) {
      cleanNumber = '+$cleanNumber';
    }

    final Uri phoneUri = Uri.parse('tel:$cleanNumber');
    debugPrint('Attempting to call: $cleanNumber');

    try {
      if (!await launchUrl(phoneUri)) {
        debugPrint('Could not launch phone call');
      }
    } catch (e) {
      debugPrint('Error launching phone call: $e');
    }
  }

  void _enviarMensajeWhatsApp(String phoneNumber) async {
    // Clean the phone number by removing any non-digit characters
    String cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    // Ensure the number starts with + if it's an international number
    if (!cleanNumber.startsWith('+') && cleanNumber.length > 10) {
      cleanNumber = '+$cleanNumber';
    }

    debugPrint('Attempting to message: $cleanNumber');

    // First try to launch WhatsApp
    final Uri whatsappUri = Uri.parse('https://wa.me/$cleanNumber');
    debugPrint('WhatsApp URI: $whatsappUri');

    try {
      if (!await launchUrl(whatsappUri)) {
        debugPrint('WhatsApp not available, trying SMS');
        // If WhatsApp is not installed, try SMS
        final Uri smsUri = Uri.parse('sms:$cleanNumber');
        debugPrint('SMS URI: $smsUri');

        if (!await launchUrl(smsUri)) {
          debugPrint('Could not launch SMS');
        }
      }
    } catch (e) {
      debugPrint('Error launching message: $e');
    }
  }

  void _editarDireccion(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        TextEditingController addressController =
            TextEditingController(text: address);

        return AlertDialog(
          title: const Text('Editar Dirección'),
          content: TextField(
            controller: addressController,
            decoration: const InputDecoration(
              hintText: 'Ingrese nueva dirección',
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Guardar'),
              onPressed: () {
                onAddressChanged(addressController.text);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

class MapsDteail extends StatelessWidget {
  final double latitude;
  final double longitude;

  const MapsDteail({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  // Función para abrir Google Maps
  Future<void> _openInGoogleMaps() async {
    await GoogleMapsLauncher.openLocation(LatLng(latitude, longitude));
  }

  @override
  Widget build(BuildContext context) {
    // Variable de entorno para controlar redirección a Google Maps
    const bool enableMapsRedirect =
        bool.fromEnvironment('ENABLE_MAPS_REDIRECT', defaultValue: false);

    // URL para Static Maps API (mucho más económico)
    // Nota: En producción, debes usar una variable de entorno o constante segura
    const String mapsApiKey = String.fromEnvironment('MAPS_API_KEY',
        defaultValue: 'AIzaSyCdI3C2tp7O10DJk3RUfelU4osjQueTb_L8');

    final String staticMapUrl =
        'https://maps.googleapis.com/maps/api/staticmap?'
        'center=$latitude,$longitude&'
        'zoom=15&'
        'size=400x200&'
        'scale=2&' // Para pantallas de alta resolución
        'markers=color:red%7Csize:mid%7C$latitude,$longitude&'
        'style=feature:poi%7Cvisibility:simplified&' // Simplificar POIs
        'key=$mapsApiKey';

    return ClipRRect(
      borderRadius: BorderRadius.circular(12.0),
      child: GestureDetector(
        onTap: enableMapsRedirect ? _openInGoogleMaps : null,
        child: Stack(
          children: [
            // Imagen del mapa estático
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Image.network(
                staticMapUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  // Usar el widget MapLoader reutilizable
                  return MapLoader(
                    progress: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                    showPercentage: loadingProgress.expectedTotalBytes != null,
                    message: 'Cargando mapa estático...',
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  // Fallback a mapa interactivo si falla el estático
                  return GoogleMapAdapter(
                    center: LatLng(latitude, longitude),
                    zoom: 15.0,
                    interactive: false,
                    markers: [LatLng(latitude, longitude)],
                  );
                },
              ),
            ),
            // Overlay con ícono para indicar que es clickeable (solo si está habilitado)
            if (enableMapsRedirect)
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.launch, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Abrir en Maps',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
