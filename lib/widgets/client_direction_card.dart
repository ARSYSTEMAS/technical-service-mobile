import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tsmobile/core/theme/tema.dart';

class EditTicketDetailCard extends StatelessWidget {
  final String code;
  final String clientName;
  final String status;
  final String type;
  final String title;
  final String description;
  final String location;
  final String product;
  final String brand;
  final DateTime creationDateTime;
  final ValueChanged<String> onLocationChanged;

  EditTicketDetailCard({
    required this.code,
    required this.clientName,
    required this.status,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.product,
    required this.brand,
    required this.creationDateTime,
    required this.onLocationChanged,
  });

  Color _getChipColor(String status) {
    switch (status) {
      case 'Creada':
        return Colors.lightBlue.shade300;
      case 'Aprobada':
        return Colors.lightGreen.shade300;
      case 'En proceso':
        return Colors.deepOrange.shade200;
      case 'Resuelto':
        return Colors.deepPurple.shade200;
      case 'Cerrado':
        return Colors.pink.shade200;
      default:
        return Colors.grey.shade300;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'Creada':
        return Icons.check_circle_outline;
      case 'Aprobada':
        return Icons.thumb_up_alt_outlined;
      case 'En proceso':
        return Icons.sync;
      case 'Resuelto':
        return Icons.done_all;
      case 'Cerrado':
        return Icons.lock_outline;
      default:
        return Icons.info_outline;
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat.yMMMMd().format(date);
  }

  String _formatTime(DateTime date) {
    return DateFormat.Hm().format(date);
  }

  void _editarUbicacion(BuildContext context, String currentLocation) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        TextEditingController locationController =
            TextEditingController(text: currentLocation);

        return AlertDialog(
          title: Text('Editar Ubicación'),
          content: TextField(
            controller: locationController,
            decoration: InputDecoration(
              hintText: 'Ingrese nueva dirección',
            ),
          ),
          actions: [
            TextButton(
              child: Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('Guardar'),
              onPressed: () {
                onLocationChanged(locationController.text);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: EdgeInsets.all(16.0),
      color: Theme.of(context).cardColor,
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              child: Chip(
                label: Text(status,
                    style: TextStyle(
                        color: isDarkMode
                            ? Theme.of(context).colorScheme.onSurface
                            : Theme.of(context).colorScheme.onPrimary)),
                backgroundColor: _getChipColor(status),
                avatar: Icon(_getStatusIcon(status),
                    color: isDarkMode
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onPrimary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.0),
                  side: BorderSide(color: Colors.transparent),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow(context, 'Código:', code),
                _buildDetailRow(context, 'Cliente:', clientName),
                _buildDetailRow(context, 'Tipo:', type),
                _buildDetailRow(context, 'Título:', title),
                _buildDetailRow(
                    context, 'Fecha:', _formatDate(creationDateTime)),
                _buildDetailRow(
                    context, 'Hora:', _formatTime(creationDateTime)),
                SizedBox(height: 8),
                Text('Descripción:',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleMedium?.color)),
                Text(description,
                    style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).textTheme.bodyLarge?.color)),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildDetailRow(context, 'Ubicación:', location),
                    IconButton(
                      icon: Icon(Icons.edit,
                          color: Theme.of(context).colorScheme.primary),
                      onPressed: () => _editarUbicacion(context, location),
                    ),
                  ],
                ),
                _buildDetailRow(context, 'Producto:', product),
                _buildDetailRow(context, 'Marca:', brand),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label ',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode
                      ? Theme.of(context).textTheme.titleMedium?.color
                      : Theme.of(context).textTheme.titleMedium?.color)),
          Expanded(
              child: Text(value,
                  style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).textTheme.bodyLarge?.color))),
        ],
      ),
    );
  }
}
