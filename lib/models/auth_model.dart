class User {
  final int id;
  final String name;
  final String email;
  final String geographicalcoordinates;
  final String nameComercial;
  final int ntickets;
  final int nrejectedtickets;
  final int qualification;
  final String address;
  final String latitude;
  final String longitude;
  final String? agency;
  final String phone;
  final int nparts;
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.nameComercial,
    required this.ntickets,
    required this.nrejectedtickets,
    required this.qualification,
    required this.address,
    required this.geographicalcoordinates,
    required this.latitude,
    required this.longitude,
    required this.nparts,
    this.agency,
    required this.phone,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    print('Raw JSON data: $json'); // Debug log

    // Helper function to safely convert to int
    int safeParseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is String) {
        return int.tryParse(value) ?? 0;
      }
      return 0;
    }

    // Helper function to safely convert to String
    String safeString(dynamic value) {
      if (value == null) return '';
      return value.toString();
    }

    // Helper function for geographical coordinates
    String handleGeographicalCoordinates(dynamic coords) {
      try {
        if (coords == null) return '';
        if (coords is Map<String, dynamic>) {
          if (coords['data'] is List) {
            return (coords['data'] as List).join(',');
          }
          return coords['data']?.toString() ?? '';
        }
        return '';
      } catch (e) {
        print('Error processing geographical coordinates: $e');
        return '';
      }
    }

    try {
      final user = User(
        id: safeParseInt(json['id']),
        name: safeString(json['User_name']),
        email: safeString(json['Email']),
        nameComercial: safeString(json['Name_user_comercial']),
        ntickets: safeParseInt(json['ticketsCount']),
        nparts: safeParseInt(json['partRequestCount']),
        nrejectedtickets: safeParseInt(json['Tickets_rejected']),
        qualification: safeParseInt(json['Qualification']),
        address: safeString(json['Address']),
        geographicalcoordinates:
            handleGeographicalCoordinates(json['GeographicalCoordinates']),
        latitude: safeString(json['Latitude']),
        longitude: safeString(json['Longitude']),
        agency: json['Agency']?.toString(),
        phone: safeString(json['Phone']),
      );
      print(
          'Successfully created User object: ${user.toString()}'); // Debug log
      return user;
    } catch (e, stackTrace) {
      print('Error creating User from JSON: $e');
      print('Stack trace: $stackTrace');
      print('Problematic JSON: $json');
      rethrow;
    }
  }

  @override
  String toString() {
    return 'User{id: $id, name: $name, email: $email, nameComercial: $nameComercial, '
        'ntickets: $ntickets, nparts: $nparts, nrejectedtickets: $nrejectedtickets, '
        'qualification: $qualification, address: $address, latitude: $latitude, '
        'longitude: $longitude, agency: $agency, phone: $phone}';
  }
}
