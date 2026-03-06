import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/features/auth/screens/login_screen.dart';
import 'package:tsmobile/providers/geolocation_provider.dart';
import 'package:tsmobile/providers/user_provider.dart';
import 'package:tsmobile/widgets/background_location_control.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tsmobile/services/auth_service.dart';

class ProfileUser extends StatefulWidget {
  static const String route = 'profile-ticket-route';

  const ProfileUser({super.key});

  @override
  _EditProfileWidgetState createState() => _EditProfileWidgetState();
}

class _EditProfileWidgetState extends State<ProfileUser> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _companyController;
  late TextEditingController _ubicationController;
  late TextEditingController _phoneController;
  final MapController mapController = MapController();
  bool _showSaveButton = false;
  bool _isInitialized = false;
  LatLng? _currentLocation;
  String appVersion = '';

  @override
  void initState() {
    super.initState();
    // Initialize controllers with empty values
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _addressController = TextEditingController();
    _companyController = TextEditingController();
    _ubicationController = TextEditingController();
    _phoneController = TextEditingController();

    // Load user data and get app version after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserData();
      _getCurrentLocation();
      _getAppVersion();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _companyController.dispose();
    _ubicationController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    debugPrint('Starting manual location update...');
    try {
      final geolocationProvider =
          Provider.of<GeolocationProvider>(context, listen: false);
      debugPrint('Requesting current location from GeolocationProvider...');
      await geolocationProvider.getCurrentLocation();

      // Check for location data from both services
      if (geolocationProvider.locationData != null &&
          geolocationProvider.locationData!.latitude != null &&
          geolocationProvider.locationData!.longitude != null) {
        debugPrint('Location data received from new service:');
        debugPrint('Latitude: ${geolocationProvider.locationData!.latitude}');
        debugPrint('Longitude: ${geolocationProvider.locationData!.longitude}');
        if (mounted) {
          setState(() {
            _currentLocation = LatLng(
              geolocationProvider.locationData!.latitude!,
              geolocationProvider.locationData!.longitude!,
            );
          });
          debugPrint('Location updated in state with new service data');
        }
      } else if (geolocationProvider.currentPosition != null) {
        debugPrint('Location data received from old service:');
        debugPrint(
            'Latitude: ${geolocationProvider.currentPosition!.latitude}');
        debugPrint(
            'Longitude: ${geolocationProvider.currentPosition!.longitude}');
        if (mounted) {
          setState(() {
            _currentLocation = LatLng(
              geolocationProvider.currentPosition!.latitude,
              geolocationProvider.currentPosition!.longitude,
            );
          });
          debugPrint('Location updated in state with old service data');
        }
      } else {
        debugPrint('No location data available from either service');
      }

      // Start location tracking if not already active
      if (!geolocationProvider.isTrackingLocation) {
        debugPrint('Starting background location tracking...');
        await geolocationProvider.startLocationTracking();
        debugPrint('Background location tracking started successfully');
      } else {
        debugPrint('Background location tracking is already active');
      }
    } catch (e) {
      debugPrint('Error getting current location: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
    }
  }

  Future<void> _loadUserData() async {
    if (!mounted) return;

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.obatinUserData();

      if (!mounted) return;

      if (userProvider.user != null) {
        setState(() {
          _nameController.text = userProvider.user!.name;
          _emailController.text = userProvider.user!.email;
          _addressController.text = userProvider.user!.address;
          _companyController.text = userProvider.user!.nameComercial;
          _ubicationController.text = userProvider.user!.address;
          _phoneController.text = userProvider.user!.phone;
          _isInitialized = true;

          // If user has location data, use it for the map
          if (userProvider.user!.latitude != null &&
              userProvider.user!.longitude != null) {
            try {
              _currentLocation = LatLng(
                double.parse(userProvider.user!.latitude),
                double.parse(userProvider.user!.longitude),
              );
            } catch (e) {
              debugPrint('Error parsing location coordinates: $e');
            }
          }
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cargar los datos del usuario: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _logout() async {
    try {
      // Unregister device token in backend
      await AuthService().logout();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      if (!mounted) return;

      // Stop location tracking when logging out
      final geolocationProvider =
          Provider.of<GeolocationProvider>(context, listen: false);
      await geolocationProvider.stopLocationTracking();

      // Navigate to login screen and remove all previous routes
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cerrar sesión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _getAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        appVersion = packageInfo.version;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    if (userProvider.error != null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          title: Text(
            'Perfil',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _logout,
              tooltip: 'Cerrar sesión',
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Error al cargar el perfil',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  userProvider.error!,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _loadUserData(),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        title: Text(
          'Perfil',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary,
              ),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.logout,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: _logout,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: userProvider.isLoading || !_isInitialized
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cargando perfil...',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Profile Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          child: Text(
                            userProvider.user?.name
                                    .substring(0, 1)
                                    .toUpperCase() ??
                                '',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onPrimary,
                                ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Hola, ${userProvider.user?.name ?? ''}',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          userProvider.user?.email ?? '',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer
                                        .withOpacity(0.7),
                                  ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Stats Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          icon: Icons.confirmation_number_outlined,
                          label: 'Totales',
                          value: userProvider.user?.ntickets ?? 0,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          icon: Icons.confirmation_number_outlined,
                          label: 'Rechazados',
                          value: userProvider.user?.nrejectedtickets ?? 0,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Form Card
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withOpacity(0.2),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.account_circle_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Información de la cuenta',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildTextField(
                              controller: _nameController,
                              label: 'Nombre',
                              icon: Icons.person_outline,
                              enabled: false,
                            ),
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email',
                              icon: Icons.email_outlined,
                              enabled: false,
                            ),
                            _buildTextField(
                              controller: _addressController,
                              label: 'Dirección',
                              icon: Icons.location_on_outlined,
                              enabled: false,
                            ),
                            // _buildTextField(
                            //   controller: _companyController,
                            //   label: 'Empresa',
                            //   icon: Icons.business_outlined,
                            //   enabled: false,
                            // ),
                            // _buildTextField(
                            //   controller: _ubicationController,
                            //   label: 'Sucursal',
                            //   icon: Icons.store_outlined,
                            //   enabled: false,
                            // ),
                            _buildTextField(
                              controller: _phoneController,
                              label: 'Teléfono',
                              icon: Icons.phone_outlined,
                              enabled: false,
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Map Card
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withOpacity(0.2),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.map_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Mi ubicación',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.my_location),
                                onPressed: _getCurrentLocation,
                                tooltip: 'Actualizar ubicación',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            height: 300,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .outline
                                    .withOpacity(0.2),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: _currentLocation == null
                                  ? const Center(
                                      child: Text('Ubicación no disponible'),
                                    )
                                  : FlutterMap(
                                      mapController: mapController,
                                      options: MapOptions(
                                        initialCenter: _currentLocation!,
                                        initialZoom: 15.0,
                                        // Disable map interactions to prevent movement
                                        interactionOptions:
                                            const InteractionOptions(
                                          flags: InteractiveFlag.none,
                                        ),
                                        onMapReady: () {
                                          // Center the map on the current location when it's ready
                                          mapController.move(
                                              _currentLocation!, 15.0);
                                        },
                                      ),
                                      children: [
                                        TileLayer(
                                          urlTemplate:
                                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                          userAgentPackageName:
                                              'com.example.tsmobile',
                                        ),
                                        MarkerLayer(
                                          markers: [
                                            Marker(
                                              point: _currentLocation!,
                                              child: Icon(
                                                Icons.location_on,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .secondary,
                                                size: 40,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          if (_currentLocation != null) ...[
                            const SizedBox(height: 12),
                            Consumer<GeolocationProvider>(
                              builder: (context, provider, _) {
                                return Text(
                                  'Dirección: ${provider.coordinates.isNotEmpty ? provider.coordinates : "Obteniendo dirección..."}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                );
                              },
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Coordenadas: ${_currentLocation!.latitude.toStringAsFixed(6)}, ${_currentLocation!.longitude.toStringAsFixed(6)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.outline,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Location Tracking Card
                  const BackgroundLocationControl(),

                  const SizedBox(height: 24),

                  // Version information
                  Center(
                    child: Text(
                      'Versión $appVersion',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    bool enabled = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            icon,
            color: Theme.of(context).colorScheme.outline,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
            ),
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface.withOpacity(0.5),
        ),
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required int value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w500,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value.toString(),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
