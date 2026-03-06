import 'package:flutter/material.dart';

enum TicketStatus {
  newTicket(1, 'Nuevo', Icons.create, Color(0xff3191E0)),
  closed(2, 'Cerrado', Icons.check_circle, Color(0xffE03183)),
  rejected(3, 'Rechazado', Icons.cancel, Color(0xff8A8CE9)),
  inProgress(4, 'En Progreso', Icons.work, Color(0xffE66B24)),
  paused(5, 'En Pausa', Icons.pause, Color(0xff502557)),
  cancelled(6, 'Cancelado', Icons.cancel_schedule_send, Color(0xff5944B4)),
  resolved(7, 'Por Calificar', Icons.check_circle, Color(0xff15C993)),
  reassigned(8, 'Reasignado', Icons.info, Color(0xff15C993)),
  closedSap(9, 'Cerrado SAP', Icons.check_circle, Color(0xffE03183));

  final int id;
  final String displayName;
  final IconData icon;
  final Color color;

  const TicketStatus(this.id, this.displayName, this.icon, this.color);

  static TicketStatus fromId(int id) {
    return TicketStatus.values.firstWhere(
      (status) => status.id == id,
      orElse: () => TicketStatus.newTicket,
    );
  }

  static TicketStatus fromString(String status) {
    return TicketStatus.values.firstWhere(
      (s) => s.displayName.toLowerCase() == status.toLowerCase(),
      orElse: () => TicketStatus.newTicket,
    );
  }
}
