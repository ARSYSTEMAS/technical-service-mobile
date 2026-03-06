import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/core/enums/branch.dart';

class NewTicketDetailCard extends StatelessWidget {
  final String code;
  final String clientName;
  final String clientId;
  final String status;
  final String type;
  final String title;
  final String description;
  final String location;
  final String product;
  final String brand;
  final String creationDateTime;
  final String model;
  final String manufSN;
  final String branchCode;
  final String callID;

  NewTicketDetailCard({
    required this.code,
    required this.clientName,
    required this.clientId,
    required this.status,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.product,
    required this.brand,
    required this.model,
    required this.manufSN,
    required this.branchCode,
    required this.callID,
    required DateTime creationDateTime,
  }) : creationDateTime =
            DateFormat('dd/MM/yyyy HH:mm').format(creationDateTime);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section with Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ticket #$code',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              _buildStatusChip(context, status),
            ],
          ),
          const SizedBox(height: 24),

          // Client Information Section
          _buildSection(
            context,
            'Información del Cliente',
            Icons.person_outline,
            [
              _buildInfoRow(context, 'Nombre:', clientName),
              _buildInfoRow(context, 'ID Cliente:', clientId),
              _buildInfoRow(context, 'Ubicación:', location),
            ],
          ),
          const SizedBox(height: 24),

          // Ticket Details Section
          _buildSection(
            context,
            'Detalles del Ticket',
            Icons.description_outlined,
            [
              _buildInfoRow(context, 'Título:', title),
              _buildInfoRow(context, 'Descripción:', description),
              _buildInfoRow(
                  context, 'Sucursal:', Branch.fromCode(branchCode).name),
              _buildInfoRow(context, 'Llamada de Servicio:', callID),
              _buildInfoRow(context, 'Fecha de Creación:', creationDateTime),
            ],
          ),
          const SizedBox(height: 24),

          // Product Information Section
          _buildSection(
            context,
            'Información del Producto',
            Icons.inventory_2_outlined,
            [
              _buildInfoRow(context, 'Producto:', product),
              _buildInfoRow(context, 'Marca:', brand),
              _buildInfoRow(context, 'Modelo:', model),
              _buildInfoRow(context, 'Número de Serie:', manufSN),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, IconData icon,
      List<Widget> children) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.textTheme.titleMedium?.color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.textTheme.bodyLarge?.color,
            ),
            softWrap: true,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context, String status) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case '1':
        statusColor = Colors.orange;
        statusText = 'Abierto';
        statusIcon = Icons.pending_actions;
        break;
      case '2':
        statusColor = Colors.blue;
        statusText = 'En Proceso';
        statusIcon = Icons.sync;
        break;
      case '3':
        statusColor = Colors.red;
        statusText = 'Rechazado';
        statusIcon = Icons.cancel;
        break;
      case '4':
        statusColor = Colors.green;
        statusText = 'Aceptado';
        statusIcon = Icons.check_circle;
        break;
      case '5':
        statusColor = Colors.purple;
        statusText = 'Completado';
        statusIcon = Icons.done_all;
        break;
      default:
        statusColor = Colors.grey;
        statusText = 'Desconocido';
        statusIcon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(isDarkMode ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withOpacity(isDarkMode ? 0.4 : 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, size: 16, color: statusColor),
          const SizedBox(width: 4),
          Text(
            statusText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}
