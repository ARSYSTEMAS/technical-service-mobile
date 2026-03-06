import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

class Visit {
  final int id;
  String title;
  final int type;
  final int ticketId;
  DateTime visitDate;
  String? observations;
  List<Reprogramming> reprogramming;
  final Map<String, dynamic>? meta;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  int status;
  String? imageSolicitud;
  String? imagePresupuesto;
  String? imageReparacion;
  bool necesitaRepuesto;
  List<String> services;
  List<String> selectedRepuestos;
  List<String> selectedServicios;

  Visit({
    required this.id,
    required this.title,
    required this.type,
    required this.ticketId,
    required this.visitDate,
    this.observations,
    required this.reprogramming,
    this.meta,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    this.imageSolicitud,
    this.imagePresupuesto,
    this.imageReparacion,
    required this.necesitaRepuesto,
    required this.services,
    required this.selectedRepuestos,
    required this.selectedServicios,
  });

  factory Visit.fromJson(Map<String, dynamic> json) {
    var reprogrammingList = json['reprogramming'] != null &&
            json['reprogramming']['other'] != null &&
            json['reprogramming']['other'] is List
        ? json['reprogramming']['other'] as List<dynamic>
        : [];

    return Visit(
      id: json['id'],
      title: json['title'] ?? '',
      type: json['type'],
      ticketId: json['ticket_id'],
      visitDate: _parseCaracasDate(json['visit_date']),
      observations: json['observations'] ?? '',
      reprogramming: reprogrammingList
          .map((item) => Reprogramming.fromJson(item))
          .toList(),
      meta: json['meta'] is Map<String, dynamic> ? json['meta'] : null,
      deletedAt: _nullableCaracasDate(json['deleted_at']),
      createdAt: _parseCaracasDate(json['created_at']),
      updatedAt: _parseCaracasDate(json['updated_at']),
      status: json['status'] ?? 1,
      imageSolicitud: json['image_solicitud'] ?? '',
      imagePresupuesto: json['image_presupuesto'] ?? '',
      imageReparacion: json['image_reparacion'] ?? '',
      necesitaRepuesto: json['necesitaRepuesto'] ?? false,
      services: List<String>.from(json['services'] ?? []),
      selectedRepuestos: List<String>.from(json['selectedRepuestos'] ?? []),
      selectedServicios: List<String>.from(json['selectedServicios'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'ticket_id': ticketId,
      'visit_date': visitDate.toIso8601String(),
      'observations': observations,
      'reprogramming': {
        'other': reprogramming.map((item) => item.toJson()).toList(),
      },
      'meta': meta,
      'deleted_at': deletedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'status': status,
      'image_solicitud': imageSolicitud,
      'image_presupuesto': imagePresupuesto,
      'image_reparacion': imageReparacion,
      'necesitaRepuesto': necesitaRepuesto,
      'services': services,
      'selectedRepuestos': selectedRepuestos,
      'selectedServicios': selectedServicios,
    };
  }
}

class Reprogramming {
  final String reason;
  final DateTime newDate;
  final String extendReason;
  final DateTime oldDate;

  Reprogramming({
    required this.reason,
    required this.newDate,
    required this.extendReason,
    required this.oldDate,
  });

  factory Reprogramming.fromJson(Map<String, dynamic> json) {
    return Reprogramming(
      reason: json['reason'],
      newDate: _parseCaracasDate(json['new_date']),
      extendReason: json['extend_reason'],
      oldDate: _parseCaracasDate(json['old_date']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reason': reason,
      'new_date': newDate.toIso8601String(),
      'extend_reason': extendReason,
      'old_date': oldDate.toIso8601String(),
    };
  }

  String formattedNewDate() {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(newDate);
  }

  String formattedOldDate() {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(oldDate);
  }
}

final tz.Location _caracasLocation = tz.getLocation('America/Caracas');

DateTime _parseCaracasDate(dynamic value) {
  if (value == null) {
    return tz.TZDateTime.now(_caracasLocation);
  }

  if (value is DateTime) {
    final localValue = value.isUtc ? value.toLocal() : value;
    return tz.TZDateTime.from(localValue, _caracasLocation);
  }

  if (value is int) {
    final parsed = DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    return tz.TZDateTime.from(parsed, _caracasLocation);
  }

  final stringValue = value.toString().trim();
  if (stringValue.isEmpty) {
    return tz.TZDateTime.now(_caracasLocation);
  }

  final hasExplicitOffset =
      RegExp(r'([+-]\d{2}:?\d{2}|Z)$', caseSensitive: false)
          .hasMatch(stringValue);

  DateTime parsed;
  try {
    parsed = DateTime.parse(stringValue);
  } catch (_) {
    final fallbackFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
    parsed = fallbackFormat.parse(stringValue, true);
  }

  if (hasExplicitOffset || parsed.isUtc) {
    return tz.TZDateTime.from(parsed.toUtc(), _caracasLocation);
  }

  return tz.TZDateTime(
    _caracasLocation,
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  );
}

DateTime? _nullableCaracasDate(dynamic value) {
  if (value == null) return null;
  return _parseCaracasDate(value);
}
