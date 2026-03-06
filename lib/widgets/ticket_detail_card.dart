import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/providers/visit_provider.dart';
import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:tsmobile/core/enums/ticket_status.dart';
import 'package:tsmobile/core/theme/tema.dart';

import '../models/visit_model.dart';

class TicketDetailCard extends StatefulWidget {
  final String ticketId;
  final String branchName;
  final String model;
  final String manufSN;

  // Constructor with required
  TicketDetailCard({
    required this.ticketId,
    this.branchName = 'N/A',
    this.model = 'N/A',
    this.manufSN = 'N/A',
  });

  @override
  _TicketDetailCardState createState() => _TicketDetailCardState();
}

class _TicketDetailCardState extends State<TicketDetailCard> {
  late DateTime _scheduledVisit;
  String? _rescheduleReason;
  final visitService = new VisitService();
  DateTime? _selectedDate;
  TextEditingController _dateController = TextEditingController();
  TextEditingController _notesController = TextEditingController();
  late Future<void> _fetchDataFuture;
  @override
  void initState() {
    super.initState();
    _fetchDataFuture = _fetchData();
  }

  Future<void> _fetchData() async {
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    final visitProvider = Provider.of<VisitProvider>(context, listen: false);

    await Future.wait([
      ticketProvider.loadTicketById(widget.ticketId),
      visitProvider.fetchVisitsByTicket(widget.ticketId)
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _fetchDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else {
          return Consumer2<TicketProvider, VisitProvider>(
            builder: (context, ticketProvider, visitProvider, child) {
              final ticket = ticketProvider.ticketInfo;
              final visits = visitProvider.visits;

              if (ticket == null) {
                return Center(child: Text('No se encontró el ticket'));
              }

              return Card(
                color: Theme.of(context).cardColor,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 0,
                        top: 0,
                        child: _buildStatusChip(ticket.status.toString()),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /*Text(
                            ticket.title,
                            style: AppStyle.txtPoppinsSemiBold18Black,
                          ),*/
                          const SizedBox(height: 16),
                          _buildDetailRow(
                              context, 'Código:', ticket.id.toString()),
                          _buildDetailRow(context, 'Cliente:',
                              ticket.customerName.toString()),
                          // _buildDetailRow(context, 'Tipo:', 'Reparación'),
                          _buildDetailRow(context, 'Fecha:',
                              ticket.createdAt.toLocal().toString()),
                          _buildDetailRowLarge(
                              context, 'Título:', ticket.title),
                          _buildDetailRowLarge(context, 'Producto:',
                              ticket.serviceCallDetail['itemName'] ?? ''),
                          _buildDetailRowLarge(context, 'SKU:',
                              ticket.serviceCallDetail['itemCode'] ?? ''),
                          _buildDetailRowLarge(
                              context, 'Sucursal:', widget.branchName),
                          _buildDetailRowLarge(context, 'Modelo:',
                              ticket.serviceCallDetail['U_DK_Modelo'] ?? ''),
                          _buildDetailRowLarge(context, 'Número de Serie:',
                              ticket.serviceCallDetail['manufSN'] ?? ''),
                          _buildDetailRowLarge(context, 'Detalle:',
                              ticket.serviceCallDetail['descrption'] ?? ''),
                          _buildScheduledVisitRow(visits),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }
      },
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
                    : Theme.of(context).textTheme.bodyLarge?.color,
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
                    : Theme.of(context).textTheme.bodyLarge?.color,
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

  Widget _buildStatusChip(String status) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ticketStatus = TicketStatus.fromId(int.parse(status));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: ticketStatus.color.withOpacity(isDarkMode ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: ticketStatus.color.withOpacity(isDarkMode ? 0.4 : 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ticketStatus.icon, size: 16, color: ticketStatus.color),
          const SizedBox(width: 4),
          Text(
            ticketStatus.displayName,
            style: AppStyle.txtPoppinsSemiBold14Black.copyWith(
              color: ticketStatus.color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat.yMd().format(picked);
      });
    }
  }

  void _saveDetails() async {
    final visitProvider = Provider.of<VisitProvider>(context, listen: false);
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    await visitProvider.fetchVisitsByTicket(widget.ticketId);

    var finalIdVisit = visitProvider.visits[0].id;
    DateTime dateTime = DateFormat('MM/dd/yyyy').parse(_dateController.text);
    Map<String, dynamic> data = {
      "new_date": DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime).toString(),
      "extend_reason": _notesController.text,
      "reason": "3"
    };

    Visit? visit = await visitService.sendDataVisitReprogramming(
        data, finalIdVisit.toString());
    await visitProvider.fetchVisitsByTicket(widget.ticketId);
    await ticketProvider.loadTicketById(widget.ticketId);

    if (visit != null) {
      // Maneja la visita recibida en la respuest
      print('Visita recibida: ${visit.title}');
    } else {
      print('Error al enviar y recibir la visita.');
    }

    Navigator.pop(context);
  }

  String getStatusFromNumber(int number) {
    return TicketStatus.fromId(number).displayName;
  }

  Widget _buildScheduledVisitRow(visits) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 100,
            child: Text(
              'Visita:',
              style: AppStyle.txtPoppinsBold14Black.copyWith(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              visits.isNotEmpty && visits[0].visitDate != null
                  ? DateFormat('dd/MM/yyyy').format(visits[0].visitDate!)
                  : ' - ',
              style: AppStyle.txtPoppinsRegular14Black.copyWith(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          if (visits.isNotEmpty && visits[0].visitDate != null)
            IconButton(
              icon: Icon(Icons.calendar_today,
                  color: Theme.of(context).colorScheme.primary),
              onPressed: () => _showAcceptedFormModal(context),
            ),
        ],
      ),
    );
  }

  void _showAcceptedFormModal(BuildContext context) {
    bool _isSaveButtonEnabled = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            void _validateModalForm() {
              setModalState(() {
                _isSaveButtonEnabled = _dateController.text.isNotEmpty &&
                    _notesController.text.isNotEmpty;
              });
            }

            return Padding(
              // Add padding to account for the keyboard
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
                      'Agendar visita',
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
                      decoration:
                          const InputDecoration(labelText: 'Notas adicionales'),
                      maxLines: null,
                      onChanged: (text) => _validateModalForm(),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Motivo de Reprogramación',
                      ),
                      items: [
                        'Cliente no disponible',
                        'Agenda ocupada',
                        'Imprevisto'
                      ]
                          .map((reason) => DropdownMenuItem<String>(
                                value: reason,
                                child: Text(reason),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _rescheduleReason = value;
                        });
                      },
                      value: _rescheduleReason,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaveButtonEnabled ? _saveDetails : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary,
                        ),
                        child: Text('Guardar'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
