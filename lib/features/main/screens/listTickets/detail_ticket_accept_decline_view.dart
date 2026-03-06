import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/core/enums/ticket_status.dart';
import 'package:tsmobile/core/enums/branch.dart';
import 'package:tsmobile/features/main/screens/listTickets/ticket_accepted_progress.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:tsmobile/widgets/new_ticket_detail_client_info.dart';
import '../location_map_distance.dart';

class TicketDetailPageView extends StatefulWidget {
  static const String route = 'detail-view-ticket-route';

  final String ticketId;
  const TicketDetailPageView({super.key, this.ticketId = ''});

  @override
  _TicketDetailPageState createState() => _TicketDetailPageState();
}

void _showLoadingDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );
    },
  );
}

void _hideLoadingDialog(BuildContext context) {
  Navigator.of(context).pop();
}

class _TicketDetailPageState extends State<TicketDetailPageView> {
  // String _status = 'pending';
  String _selectedReason = 'No especificado';
  late Future<void> _loadTicketFuture;

  TextEditingController _dateController = TextEditingController();
  TextEditingController _notesController = TextEditingController();
  DateTime? _selectedDate;

  Future<void> _saveDetails() async {
    if (_selectedDate == null) {
      return;
    }

    try {
      _showLoadingDialog(context);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final idTicket = widget.ticketId.toString();
      String? token = prefs.getString('auth_token');
      final visistService = VisitService();

      final Map<String, dynamic> data = {
        'start_date': _selectedDate!.toIso8601String(),
        'additional_notes': _notesController.text,
        'status': TicketStatus.inProgress.id,
      };

      final ticketProvider =
          Provider.of<TicketProvider>(context, listen: false);
      final item = ticketProvider.ticketInfo;
      await ticketProvider.updateTicket(item!, data);

      // Actualizar el estado global del ticket para que la lista se refresque
      await ticketProvider.refreshTickets();

      _hideLoadingDialog(context);

      Fluttertoast.showToast(
          msg: 'Detalles guardados exitosamente',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: Theme.of(context).colorScheme.primary,
          textColor: Theme.of(context).colorScheme.onPrimary,
          fontSize: 16.0);
      print('Se ha aceptado el ticket exitosamente');

      // Navigate to TicketAcceptedProgressDetailPage with the same ticket ID
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => TicketAcceptedProgressDetailPage(
            ticketId: widget.ticketId,
          ),
        ),
      );
    } catch (e) {
      _hideLoadingDialog(context);
      Fluttertoast.showToast(
          msg: 'Error al guardar los detalles',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: Theme.of(context).colorScheme.error,
          textColor: Theme.of(context).colorScheme.onError,
          fontSize: 16.0);
      print('Error al conectar con el servidor: $e');
    }
  }

  Future<void> _saveDetailsRejected() async {
    final Map<String, dynamic> data = {
      'start_date': DateTime.now().toIso8601String(),
      'additional_notes': _notesController.text,
      'status': TicketStatus.rejected.id,
    };

    _showLoadingDialog(context);
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final ticketProvider =
          Provider.of<TicketProvider>(context, listen: false);
      final item = ticketProvider.ticketInfo;
      await ticketProvider.updateTicket(item!, data);

      // Actualizar la lista de tickets para reflejar el cambio inmediatamente
      await ticketProvider.refreshTickets();

      _hideLoadingDialog(context);

      Fluttertoast.showToast(
          msg: 'Ticket rechazado exitosamente',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: Theme.of(context).colorScheme.primary,
          textColor: Theme.of(context).colorScheme.onPrimary,
          fontSize: 16.0);
      print('Ticket rechazado exitosamente');

      // Pop back to the list screen
      Navigator.pop(context);
    } catch (e) {
      _hideLoadingDialog(context);
      Fluttertoast.showToast(
          msg: 'Error al rechazar el ticket',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: Theme.of(context).colorScheme.error,
          textColor: Theme.of(context).colorScheme.onError,
          fontSize: 16.0);
      print('Error al conectar con el servidor: $e');
    }
  }

  final List<String> _rejectionReasons = [
    'Cliente no disponible',
    'Información insuficiente',
    'Problema fuera de alcance',
    'Lugar de destino lejano',
    'Solicitud cancelada',
    'Equipo no se puede reparar',
    'No especificado'
  ];

  @override
  void initState() {
    super.initState();
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    _loadTicketFuture = ticketProvider.loadTicketById(widget.ticketId);
    initializeDateFormatting('es_VE');
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(
          days: 2)), // Cambia a 2 días para incluir la fecha actual
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat.yMd().format(picked);
      });
    }
  }

  void _showAcceptedFormModal() {
    bool _isSaveButtonEnabled = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
      ),
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async {
            Navigator.pop(context);
            return false;
          },
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setModalState) {
              void _validateModalForm() {
                setModalState(() {
                  _isSaveButtonEnabled = _dateController.text.isNotEmpty &&
                      _notesController.text.isNotEmpty;
                });
              }

              return Padding(
                padding: EdgeInsets.only(
                  left: 20.0,
                  right: 20.0,
                  top: 20.0,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20.0,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Aceptar Ticket de Servicio',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Programar primera visita',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _dateController,
                        decoration: InputDecoration(
                          labelText: 'Fecha de inicio',
                          suffixIcon: IconButton(
                            icon: Icon(
                              Icons.calendar_today,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: () => _selectDate(context),
                          ),
                        ),
                        readOnly: true,
                        onChanged: (text) => _validateModalForm(),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                            labelText: 'Motivo de Visita'),
                        maxLines: null,
                        onChanged: (text) => _validateModalForm(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaveButtonEnabled
                              ? () {
                                  Navigator.pop(context);
                                  _saveDetails();
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor:
                                Theme.of(context).colorScheme.onPrimary,
                          ),
                          child: const Text('Guardar'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showRejectedFormModal() {
    bool _isSaveButtonEnabled = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
      ),
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async {
            Navigator.pop(context);
            return false;
          },
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setModalState) {
              void _validateModalForm() {
                setModalState(() {
                  _isSaveButtonEnabled = _selectedReason.isNotEmpty &&
                      _notesController.text.isNotEmpty;
                });
              }

              return Padding(
                padding: EdgeInsets.only(
                  left: 20.0,
                  right: 20.0,
                  top: 20.0,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20.0,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Rechazar ticket',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ingrese motivo',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _selectedReason,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedReason = newValue!;
                            _validateModalForm();
                          });
                        },
                        items: _rejectionReasons
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        decoration: const InputDecoration(
                            labelText: 'Motivo de rechazo'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notesController,
                        onChanged: (text) => _validateModalForm(),
                        decoration: const InputDecoration(
                            labelText: 'Notas adicionales'),
                        maxLines: null,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaveButtonEnabled
                              ? () {
                                  Navigator.pop(context);
                                  _saveDetailsRejected();
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.error,
                            foregroundColor:
                                Theme.of(context).colorScheme.onError,
                          ),
                          child: const Text('Rechazar'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticketProvider = Provider.of<TicketProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        title: Text(
          'Detalle del Ticket',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary,
              ),
        ),
        leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: () {
              Navigator.pop(context);
            }),
      ),
      body: FutureBuilder(
        future:
            _loadTicketFuture, // Utiliza el Future inicializado en initState
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else {
            final item = ticketProvider.ticketInfo;

            if (item == null) {
              return const Center(child: Text('No se encontró el ticket'));
            }

            return Stack(
              children: [
                SingleChildScrollView(
                  child: Container(
                    color: Theme.of(context).colorScheme.background,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Ticket Detail Card
                          Card(
                            elevation: 0,
                            color: Theme.of(context).colorScheme.surface,
                            child: Column(
                              children: [
                                NewTicketDetailCard(
                                  code: item.id.toString(),
                                  clientName: item.customerName ?? '',
                                  clientId: item.serviceCallDetail['customer']
                                      .toString(),
                                  status: item.status.toString(),
                                  type: 'Reparación',
                                  title: item.title,
                                  description:
                                      item.serviceCallDetail['descrption'] ??
                                          '',
                                  product:
                                      item.serviceCallDetail['itemName'] ?? '',
                                  brand: item.serviceCallDetail['U_DK_Marca'] ??
                                      '',
                                  model:
                                      item.serviceCallDetail['U_DK_Modelo'] ??
                                          '',
                                  manufSN:
                                      item.serviceCallDetail['manufSN'] ?? '',
                                  branchCode:
                                      item.serviceCallDetail['U_DK_TIENDA'] ??
                                          '',
                                  callID: item.serviceCallDetail['callID']
                                          ?.toString() ??
                                      '',
                                  creationDateTime: item.createdAt,
                                  location: item.serviceCallDetail[
                                          'REFERENCE_DIRECTORY'] ??
                                      '${item.serviceCallDetail['City']}, ${item.serviceCallDetail['Street']}',
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0, vertical: 8.0),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _buildActionButton(
                                          context,
                                          'Aceptar',
                                          Icons.check_circle_outline,
                                          Colors.green,
                                          _showAcceptedFormModal,
                                          isEnabled: item.status == 1,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildActionButton(
                                          context,
                                          'Rechazar',
                                          Icons.cancel_outlined,
                                          Colors.red,
                                          _showRejectedFormModal,
                                          isEnabled: item.status == 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed, {
    bool isEnabled = true,
  }) {
    final theme = Theme.of(context);
    return ElevatedButton.icon(
      onPressed: isEnabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: isEnabled
            ? color.withOpacity(0.1)
            : theme.colorScheme.surfaceVariant,
        foregroundColor: isEnabled ? color : theme.colorScheme.onSurfaceVariant,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color:
                isEnabled ? color.withOpacity(0.3) : theme.colorScheme.outline,
          ),
        ),
      ),
      icon: Icon(icon, size: 24),
      label: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: isEnabled ? color : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

Widget _buildStatusChip(String status) {
  final ticketStatus = TicketStatus.fromId(int.tryParse(status) ?? 1);

  return Builder(builder: (context) {
    final theme = Theme.of(context);
    return Chip(
      label: Text(
        ticketStatus.displayName,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
      avatar: Icon(
        ticketStatus.icon,
        color: theme.colorScheme.onSurface,
      ),
      shadowColor: theme.shadowColor,
      backgroundColor: ticketStatus.color.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100.0),
        side: BorderSide(
          color: ticketStatus.color,
          width: 2.0,
        ),
      ),
    );
  });
}
