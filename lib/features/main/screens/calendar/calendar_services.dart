import 'package:flutter/material.dart';
import 'package:flutter_neat_and_clean_calendar/flutter_neat_and_clean_calendar.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/features/main/screens/menuBottom/tabs_page.dart';
import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:tsmobile/features/main/screens/listTickets/ticket_accepted_progress.dart';
import 'package:intl/intl.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<StatefulWidget> createState() {
    return _CalendarScreenState();
  }
}

class _CalendarScreenState extends State<CalendarScreen> {
  bool showEvents = true;
  List<NeatCleanCalendarEvent> _eventList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Cargar eventos del servicio al iniciar
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
        });
      }
      final serviceVisit = VisitService();
      List<NeatCleanCalendarEvent> events =
          await serviceVisit.fetchTechnicalVisits();
      if (mounted) {
        setState(() {
          _eventList = events;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error al cargar eventos: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget eventCell(BuildContext context, NeatCleanCalendarEvent event,
      String start, String end) {
    final theme = Theme.of(context);
    final startTime = event.startTime;
    final formattedTime = DateFormat('HH:mm').format(startTime);

    return GestureDetector(
      onTap: () {
        final ticketId = event.metadata?['ticketId']?.toString();
        if (ticketId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TicketAcceptedProgressDetailPage(
                ticketId: ticketId,
              ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withOpacity(0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    formattedTime,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    event.summary,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (event.description != null && event.description!.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  event.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: Theme.of(context).colorScheme.primary,
                ),
              )
            : Theme(
                data: Theme.of(context).copyWith(
                  appBarTheme: AppBarTheme(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    iconTheme: IconThemeData(
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                    actionsIconTheme: IconThemeData(
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
                child: Calendar(
                  locale: 'es_ES',
                  startOnMonday: true,
                  weekDays: const ['Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sa', 'Do'],
                  eventsList: _eventList,
                  isExpandable: true,
                  eventDoneColor: Theme.of(context).colorScheme.primary,
                  selectedColor: Theme.of(context).colorScheme.secondary,
                  selectedTodayColor: Theme.of(context).colorScheme.primary,
                  todayColor: Theme.of(context).colorScheme.primary,
                  defaultDayColor: Theme.of(context).colorScheme.onSurface,
                  defaultOutOfMonthDayColor:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  datePickerDarkTheme: ThemeData.dark().copyWith(
                    colorScheme: ColorScheme.dark(
                      primary: Theme.of(context).colorScheme.primary,
                      onPrimary: Theme.of(context).colorScheme.onPrimary,
                      surface: Theme.of(context).colorScheme.surface,
                      onSurface: Theme.of(context).colorScheme.onSurface,
                    ),
                    textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                        foregroundColor:
                            Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  datePickerLightTheme: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: Theme.of(context).colorScheme.primary,
                      onPrimary: Theme.of(context).colorScheme.onPrimary,
                      surface: Theme.of(context).colorScheme.surface,
                      onSurface: Theme.of(context).colorScheme.onSurface,
                    ),
                    textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                        foregroundColor:
                            Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  eventColor: Theme.of(context).colorScheme.primary,
                  todayButtonText: '',
                  allDayEventText: '',
                  multiDayEndText: 'Ende',
                  isExpanded: true,
                  expandableDateFormat: 'EEEE, dd. MMMM yyyy',
                  onEventSelected: (value) {
                    final ticketId = value.metadata?['ticketId']?.toString();
                    if (ticketId != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              TicketAcceptedProgressDetailPage(
                            ticketId: ticketId,
                          ),
                        ),
                      );
                    }
                  },
                  onEventLongPressed: (value) {
                    print('Event long pressed ${value.summary}');
                  },
                  onDateSelected: (value) {
                    print('Date selected $value');
                  },
                  onRangeSelected: (value) {
                    print('Range selected ${value.from} - ${value.to}');
                  },
                  datePickerType: DatePickerType.date,
                  dayOfWeekStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                      fontSize: 11),
                  showEventListViewIcon: true,
                  showEvents: showEvents,
                  eventCellBuilder: eventCell,
                ),
              ),
      ),
    );
  }
}
