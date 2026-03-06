import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/models/visit_model.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/providers/visit_provider.dart';
import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:tsmobile/widgets/visits/edit_visit_card_log.dart';

class RepairLogFormData extends StatefulWidget {
  final String ticketId;

  RepairLogFormData({required this.ticketId});

  @override
  _RepairLogFormDataState createState() => _RepairLogFormDataState();
}

class _RepairLogFormDataState extends State<RepairLogFormData> {
  final ImagePicker _picker = ImagePicker();
  late Future<void> _fetchVisitsFuture;
  int? _selectedVisitIndex;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _fetchVisitsFuture = _fetchVisits();
  }

  Future<void> _fetchVisits() async {
    final visitProvider = Provider.of<VisitProvider>(context, listen: false);
    await visitProvider.fetchVisitsByTicket(widget.ticketId);
  }

  void _navigateToEditPage(
      BuildContext context, Visit visit, String tipo, int index) {
    setState(() {
      _selectedVisitIndex =
          index; // Actualiza el índice de la visita seleccionada
    });
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EditVisitPage(visit: visit, ticketId: widget.ticketId, type: tipo),
      ),
    ).then((_) => _fetchVisits());
  }

  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _selectTime(
      BuildContext context, TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        // Store the time in 24-hour format without timezone conversion
        controller.text =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  void _showAddVisitModal(BuildContext context) {
    final theme = Theme.of(context);
    final _titleController = TextEditingController();
    final _dateController = TextEditingController();
    final _timeController = TextEditingController();
    final _formKey = GlobalKey<
        FormState>(); // Asegúrate de tener tu _formKey definido en el scope correcto

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nueva visita',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.titleLarge?.color,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            color: theme.textTheme.titleLarge?.color,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Información necesaria',
                      style: TextStyle(
                        fontSize: 16,
                        color:
                            theme.textTheme.bodyLarge?.color?.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleController,
                      style: TextStyle(
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Motivo',
                        labelStyle: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        prefixIcon: Icon(
                          Icons.description,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: theme.dividerColor,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingrese un motivo';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dateController,
                      style: TextStyle(
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Fecha',
                        labelStyle: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        prefixIcon: IconButton(
                          icon: Icon(
                            Icons.calendar_today,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                          onPressed: () =>
                              _selectDate(context, _dateController),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: theme.dividerColor,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      readOnly: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor seleccione una fecha';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _timeController,
                      style: TextStyle(
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Hora',
                        labelStyle: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        prefixIcon: IconButton(
                          icon: Icon(
                            Icons.access_time,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                          onPressed: () =>
                              _selectTime(context, _timeController),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: theme.dividerColor,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      readOnly: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor seleccione una hora';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            final date = DateFormat('dd/MM/yyyy')
                                .parse(_dateController.text);
                            final time = TimeOfDay(
                              hour:
                                  int.parse(_timeController.text.split(':')[0]),
                              minute:
                                  int.parse(_timeController.text.split(':')[1]),
                            );

                            final caracas = tz.getLocation('America/Caracas');
                            final visitDate = tz.TZDateTime(
                              caracas,
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );

                            final newVisit = Visit(
                              id: 0,
                              title: _titleController.text,
                              type: 1,
                              status: 1,
                              selectedRepuestos: [],
                              selectedServicios: [],
                              necesitaRepuesto: false,
                              ticketId: 0,
                              visitDate: visitDate,
                              reprogramming: [],
                              services: [],
                              createdAt: DateTime.now(),
                              updatedAt: DateTime.now(),
                            );

                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (BuildContext context) {
                                return AlertDialog(
                                  backgroundColor: theme.cardColor,
                                  content: Row(
                                    children: [
                                      CircularProgressIndicator(
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          theme.colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Text(
                                        "Guardando...",
                                        style: TextStyle(
                                          color:
                                              theme.textTheme.bodyLarge?.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );

                            // Espera a que _saveDetails termine de guardar la visita
                            await _saveDetails(newVisit);

                            // Previene los errores: Don't use 'BuildContext's across async gaps.
                            if (!context.mounted) return;
                            // Cierra el AlertDialog
                            Navigator.pop(context);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.save,
                              color: theme.colorScheme.onPrimary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Añadir visita',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showReprogramVisitModal(BuildContext context, Visit visit) {
    final theme = Theme.of(context);
    final _dateController = TextEditingController(
        text: DateFormat('dd/MM/yyyy').format(visit.visitDate));
  final _timeController = TextEditingController(
    text: DateFormat('HH:mm').format(visit.visitDate));
    final _reasonController = TextEditingController();
    String _selectedReason = 'Visita inicial'; // Default selected reason
    final List<String> _reasons = [
      'Visita inicial',
      'No disponibilidad del cliente',
      'No disponibilidad del técnico',
      'No disponibilidad del material',
      'No disponibilidad del vehículo',
      'Otro',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Reprogramar Visita',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Título: ${visit.title}',
                    style: TextStyle(
                      fontSize: 16,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _dateController,
                    style: TextStyle(
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Fecha',
                      labelStyle: TextStyle(
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                      prefixIcon: IconButton(
                        icon: Icon(
                          Icons.calendar_today,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        onPressed: () => _selectDate(context, _dateController),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.dividerColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    readOnly: true,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _timeController,
                    style: TextStyle(
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Hora',
                      labelStyle: TextStyle(
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                      prefixIcon: IconButton(
                        icon: Icon(
                          Icons.access_time,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        onPressed: () => _selectTime(context, _timeController),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.dividerColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    readOnly: true,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedReason,
                    style: TextStyle(
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                    items: _reasons.map((String reason) {
                      return DropdownMenuItem<String>(
                        value: reason,
                        child: Text(reason),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedReason = newValue!;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'Motivo de reprogramación',
                      labelStyle: TextStyle(
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.dividerColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_selectedReason.isEmpty ||
                            _dateController.text.isEmpty ||
                            _timeController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                  'Por favor, completa todos los campos.'),
                              backgroundColor: theme.colorScheme.error,
                            ),
                          );
                          return;
                        }

                        final date = DateFormat('dd/MM/yyyy')
                            .parse(_dateController.text);
                        final time = TimeOfDay(
                          hour: int.parse(_timeController.text.split(':')[0]),
                          minute: int.parse(_timeController.text.split(':')[1]),
                        );

                        final caracas = tz.getLocation('America/Caracas');
                        final visitDate = tz.TZDateTime(
                          caracas,
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );

                        setState(() {
                          visit.visitDate = visitDate;
                        });

                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              backgroundColor: theme.cardColor,
                              content: Row(
                                children: [
                                  CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  Text(
                                    "Guardando...",
                                    style: TextStyle(
                                      color: theme.textTheme.bodyLarge?.color,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );

                        _handleReprogramVisit(
                            context, visit.id, visit, _selectedReason);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.save,
                            color: theme.colorScheme.onPrimary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Reprogramar Visita',
                            style: TextStyle(
                              color: theme.colorScheme.onPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleReprogramVisit(
      BuildContext context, int visitId, Visit visit, String reason) async {
    await _saveDetailsUpdateReprogramming(visitId, visit, reason);

    Navigator.pop(context); // Close the loading dialog
    Navigator.pop(context); // Close the bottom sheet
  }

  Future<void> _saveDetailsUpdateReprogramming(
      int visitId, Visit newVisit, String reason) async {
    final visitProvider = Provider.of<VisitProvider>(context, listen: false);
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);

    final caracas = tz.getLocation('America/Caracas');
    final visitDate = tz.TZDateTime.from(newVisit.visitDate, caracas);
    String formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss').format(visitDate);

    Map<String, dynamic> data = {
      "new_date": formattedDate,
      "extend_reason": reason,
      "reason": "3"
    };
    var visitService = VisitService();
    Visit? visit =
        await visitService.sendDataVisitReprogramming(data, visitId.toString());

    if (visit != null) {
      print('Visita recibida: ${visit.title}');
    } else {
      print('Error al enviar y recibir la visita.');
    }

    await visitProvider.fetchVisitsByTicket(widget.ticketId);
    await ticketProvider.loadTicketById(widget.ticketId);

    if (mounted) {
      _fetchVisits(); // Refrescar las visitas después de reprogramar
    }
  }

  Future<void> _saveDetails(Visit newVisit) async {
    BuildContext? modalContext;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        modalContext = context;
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text("Guardando..."),
            ],
          ),
        );
      },
    );

    final caracas = tz.getLocation('America/Caracas');
    final visitDate = tz.TZDateTime.from(newVisit.visitDate, caracas);
    String formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss').format(visitDate);

    final Map<String, dynamic> dataVisit = {
      'visit_date': formattedDate.toString(),
      'title': newVisit.title,
      'ticket_id': widget.ticketId.toString()
    };

    final visistService = VisitService();

    var visit = await visistService.sendDataVisit(dataVisit, []);

    if (modalContext != null) {
      Navigator.pop(modalContext!); // Close the loading dialog
    }

    if (visit != null) {
      print('Visita recibida:');
      if (mounted) {
        _fetchVisits();
        Navigator.pop(context); // Close the modal bottom sheet
        final currentTheme = Theme.of(context);
        Fluttertoast.showToast(
          msg: "Visita creada exitosamente",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: currentTheme.colorScheme.primary,
          textColor: currentTheme.colorScheme.onPrimary,
          fontSize: 16.0,
        );
      }
    } else {
      print('Error al enviar y recibir la visita.');
      if (mounted) {
        final currentTheme = Theme.of(context);
        Fluttertoast.showToast(
          msg: "Error al crear la visita",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 1,
          backgroundColor: currentTheme.colorScheme.error,
          textColor: currentTheme.colorScheme.onError,
          fontSize: 16.0,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return FutureBuilder<void>(
      future: _fetchVisitsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else {
          return Consumer<VisitProvider>(
            builder: (context, visitProvider, child) {
              if (visitProvider.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              return Card(
                color: theme.cardColor,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Bitácora de visitas',
                            textAlign: TextAlign.left,
                            style: AppStyle.txtPoppinsMedium18Black.copyWith(
                              color: theme.textTheme.titleLarge?.color,
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => _showAddVisitModal(context),
                            icon: Icon(
                              Icons.add,
                              color: theme.colorScheme.onPrimary,
                            ),
                            label: Text(
                              'Nueva visita',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: visitProvider.visits.isEmpty
                          ? Center(
                              child: Text(
                                'No hay visitas registradas',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: theme.textTheme.bodyLarge?.color
                                      ?.withOpacity(0.7),
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(8.0),
                              itemCount: visitProvider.visits.length,
                              itemBuilder: (context, index) {
                                final visit = visitProvider.visits[index];
                                final visitTime =
                                    TimeOfDay.fromDateTime(visit.visitDate);
                                return Card(
                                  color: theme.cardColor,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 8.0,
                                    horizontal: 8.0,
                                  ),
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    side: BorderSide(
                                      color: _selectedVisitIndex == index
                                          ? theme.colorScheme.primary
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          visit.title.isEmpty
                                              ? 'Nueva visita'
                                              : visit.title,
                                          style: AppStyle.txtPoppinsBold14Black
                                              .copyWith(
                                            color: theme
                                                .textTheme.titleMedium?.color,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: theme
                                                .colorScheme.surfaceVariant
                                                .withOpacity(0.3),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: theme.colorScheme.outline
                                                  .withOpacity(0.1),
                                              width: 1,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.all(6),
                                                    decoration: BoxDecoration(
                                                      color: theme.colorScheme
                                                          .primaryContainer
                                                          .withOpacity(0.5),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(
                                                      Icons.calendar_today,
                                                      size: 16,
                                                      color: theme.colorScheme
                                                          .onPrimaryContainer,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Fecha',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurfaceVariant,
                                                        ),
                                                      ),
                                                      Text(
                                                        DateFormat('dd/MM/yyyy')
                                                            .format(visit
                                                                .visitDate),
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              Row(
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.all(6),
                                                    decoration: BoxDecoration(
                                                      color: theme.colorScheme
                                                          .primaryContainer
                                                          .withOpacity(0.5),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(
                                                      Icons.access_time,
                                                      size: 16,
                                                      color: theme.colorScheme
                                                          .onPrimaryContainer,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Hora',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurfaceVariant,
                                                        ),
                                                      ),
                                                      Text(
                                                        visitTime
                                                            .format(context),
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceEvenly,
                                          children: [
                                            Tooltip(
                                              message:
                                                  'Registrar servicios de la visita',
                                              child: TextButton.icon(
                                                style: TextButton.styleFrom(
                                                  backgroundColor: theme
                                                      .colorScheme
                                                      .primaryContainer,
                                                  foregroundColor: theme
                                                      .colorScheme
                                                      .onPrimaryContainer,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 12,
                                                      vertical: 8),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.checklist,
                                                  size: 20,
                                                ),
                                                label: const Text(
                                                  'Registrar servicios',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                onPressed: () =>
                                                    _navigateToEditPage(context,
                                                        visit, 'Edit', index),
                                              ),
                                            ),
                                            Tooltip(
                                              message: visit.reprogramming
                                                          .length <
                                                      3
                                                  ? 'Reprogramar visita'
                                                  : 'Límite de reprogramaciones alcanzado',
                                              child: TextButton.icon(
                                                style: TextButton.styleFrom(
                                                  backgroundColor: theme
                                                      .colorScheme
                                                      .surfaceVariant
                                                      .withOpacity(0.3),
                                                  foregroundColor: visit
                                                              .reprogramming
                                                              .length <
                                                          3
                                                      ? theme.colorScheme
                                                          .onSurfaceVariant
                                                      : theme.colorScheme
                                                          .onSurfaceVariant
                                                          .withOpacity(0.3),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 12,
                                                      vertical: 8),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                ),
                                                icon: Icon(
                                                  Icons.schedule,
                                                  size: 20,
                                                ),
                                                label: Text(
                                                  'Reprogramar',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                onPressed: visit.reprogramming
                                                            .length <
                                                        3
                                                    ? () =>
                                                        _showReprogramVisitModal(
                                                            context, visit)
                                                    : null,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        }
      },
    );
  }

  void _agregarNuevaReparacion() {
    final visitProvider = Provider.of<VisitProvider>(context, listen: false);
    setState(() {
      visitProvider.visits.add(
        Visit(
          id: 0,
          title: 'Nueva visita',
          type: 1,
          status: 1,
          selectedRepuestos: [],
          selectedServicios: [],
          necesitaRepuesto: false,
          ticketId: 0,
          visitDate: DateTime.now(),
          reprogramming: [],
          services: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    });
    _fetchVisits();
  }

  void _eliminarVisita(int index) {
    final theme = Theme.of(context);
    final scaffoldContext = context;
    final visitProvider = Provider.of<VisitProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: theme.cardColor,
          title: Text(
            'Confirmar eliminación',
            style: TextStyle(
              color: theme.textTheme.titleLarge?.color,
            ),
          ),
          content: Text(
            '¿Estás seguro de que deseas eliminar esta visita?',
            style: TextStyle(
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(
                'Aceptar',
                style: TextStyle(
                  color: theme.colorScheme.error,
                ),
              ),
              onPressed: () async {
                Navigator.of(context).pop();

                showDialog(
                  context: scaffoldContext,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      backgroundColor: theme.cardColor,
                      content: Row(
                        children: [
                          CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 20),
                          Text(
                            "Eliminando...",
                            style: TextStyle(
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );

                try {
                  final visit = await visitProvider.deleteVisits(index);

                  if (mounted) {
                    Navigator.of(scaffoldContext, rootNavigator: true).pop();
                    _fetchVisits();

                    // Only show toasts if the widget is still mounted
                    if (visit != null) {
                      final currentTheme = Theme.of(context);
                      Fluttertoast.showToast(
                        msg: "Visita eliminada exitosamente",
                        toastLength: Toast.LENGTH_SHORT,
                        gravity: ToastGravity.BOTTOM,
                        timeInSecForIosWeb: 1,
                        backgroundColor: currentTheme.colorScheme.primary,
                        textColor: currentTheme.colorScheme.onPrimary,
                        fontSize: 16.0,
                      );
                    } else {
                      final currentTheme = Theme.of(context);
                      Fluttertoast.showToast(
                        msg: "Error al eliminar la visita",
                        toastLength: Toast.LENGTH_SHORT,
                        gravity: ToastGravity.BOTTOM,
                        timeInSecForIosWeb: 1,
                        backgroundColor: currentTheme.colorScheme.error,
                        textColor: currentTheme.colorScheme.onError,
                        fontSize: 16.0,
                      );
                    }
                  }
                } catch (e) {
                  if (mounted) {
                    final currentTheme = Theme.of(context);
                    Fluttertoast.showToast(
                      msg: "Error al eliminar la visita: $e",
                      toastLength: Toast.LENGTH_SHORT,
                      gravity: ToastGravity.BOTTOM,
                      timeInSecForIosWeb: 1,
                      backgroundColor: currentTheme.colorScheme.error,
                      textColor: currentTheme.colorScheme.onError,
                      fontSize: 16.0,
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }
}
