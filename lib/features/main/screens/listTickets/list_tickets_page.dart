import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/core/enums/ticket_status.dart';
import 'package:tsmobile/features/main/screens/listTickets/detail_ticket_accept_decline_view.dart';
import 'package:tsmobile/features/main/screens/listTickets/ticket_accepted_progress.dart';
import 'package:tsmobile/models/tickets_model.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:tsmobile/widgets/reservation_item.dart';

class Status {
  final int id;
  final String? title;

  Status(this.id, this.title);
}

class TicketsListFiltered extends StatefulWidget {
  static const String route = 'technician-route';

  const TicketsListFiltered({super.key});

  @override
  _FilteredListScreenState createState() => _FilteredListScreenState();
}

class _FilteredListScreenState extends State<TicketsListFiltered>
    with TickerProviderStateMixin {
  String searchQuery = '';
  final ScrollController _scrollController = ScrollController();
  late TabController _tabController;
  List<Status> selectedTags = [];

  List<Status> tags = [
    Status(TicketStatus.newTicket.id, TicketStatus.newTicket.displayName),
    Status(TicketStatus.inProgress.id, TicketStatus.inProgress.displayName),
    Status(TicketStatus.rejected.id, TicketStatus.rejected.displayName),
    Status(TicketStatus.closed.id, TicketStatus.closed.displayName),
    Status(TicketStatus.resolved.id, TicketStatus.resolved.displayName),
    Status(TicketStatus.closedSap.id, TicketStatus.closedSap.displayName),
    Status(0, 'Todos'),
  ];

  @override
  void initState() {
    super.initState();
    // Select "Nuevos" by default
    selectedTags.add(tags[0]); // Nuevos

    _tabController = TabController(length: tags.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          selectedTags.clear();
          if (_tabController.index == tags.length - 1) {
            // "Todos" tab
            selectedTags.add(tags[_tabController.index]);
          } else {
            selectedTags.add(tags[_tabController.index]);
          }
          _updateFilters();
        });
      }
    });
    _scrollController.addListener(_scrollListener);

    // Initial load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTickets();
    });
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      _loadMoreTickets();
    }
  }

  Future<void> _loadTickets() async {
    if (!mounted) return;
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    final status = selectedTags.first.id;
    await ticketProvider.loadTickets(page: 1, status: status);
  }

  Future<void> _loadMoreTickets() async {
    if (!mounted) return;
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    if (!ticketProvider.isLoading && ticketProvider.hasMoreTickets) {
      final status = selectedTags.first.id;
      await ticketProvider.loadTickets(
          page: ticketProvider.currentPage + 1, status: status);
    }
  }

  void _updateFilters() {
    if (!mounted) return;
    final ticketProvider = Provider.of<TicketProvider>(context, listen: false);
    ticketProvider.resetPagination();
    _loadTickets();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ticketProvider = Provider.of<TicketProvider>(context);
    final filteredTickets = _filterTickets(ticketProvider.tickets);

    return GestureDetector(
      onHorizontalDragEnd: (DragEndDetails details) {
        if (details.primaryVelocity == null) return;

        if (details.primaryVelocity! > 0) {
          // Swipe right - go to previous tab
          if (_tabController.index > 0) {
            _tabController.animateTo(_tabController.index - 1);
          }
        } else if (details.primaryVelocity! < 0) {
          // Swipe left - go to next tab
          if (_tabController.index < _tabController.length - 1) {
            _tabController.animateTo(_tabController.index + 1);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.colorScheme.primary,
          title: Container(
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Buscar por producto, cliente o ticket',
                hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                prefixIcon: Icon(Icons.search,
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                  _updateFilters();
                });
              },
            ),
          ),
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.secondary.withOpacity(0.1),
                  ),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: theme.colorScheme.onPrimary,
                unselectedLabelColor:
                    theme.colorScheme.onPrimary.withOpacity(0.7),
                indicator: UnderlineTabIndicator(
                  borderSide: BorderSide(
                    color: theme.colorScheme.secondary,
                    width: 3,
                  ),
                  insets: const EdgeInsets.symmetric(horizontal: 16),
                ),
                indicatorSize: TabBarIndicatorSize.label,
                labelStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: theme.textTheme.titleMedium,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                tabs: tags.map((tag) => Tab(text: tag.title)).toList(),
                onTap: (index) {
                  setState(() {
                    selectedTags.clear();
                    if (index == tags.length - 1) {
                      // "Todos" tab
                      selectedTags.add(tags[index]);
                    } else {
                      selectedTags.add(tags[index]);
                    }
                    _updateFilters();
                  });
                },
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            setState(() {
              _updateFilters();
            });
          },
          backgroundColor: theme.colorScheme.primary,
          child: Icon(
            Icons.refresh,
            color: theme.colorScheme.onPrimary,
          ),
        ),
        body: ticketProvider.isLoading && filteredTickets.isEmpty
            ? Center(
                child: CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              )
            : filteredTickets.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color:
                              theme.colorScheme.onBackground.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No hay tickets disponibles',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color:
                                theme.colorScheme.onBackground.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No se encontraron tickets con los filtros actuales',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color:
                                theme.colorScheme.onBackground.withOpacity(0.5),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Container(
                    color: theme.colorScheme.background,
                    child: ListView.builder(
                      controller: _scrollController,
                      itemCount: filteredTickets.length +
                          (ticketProvider.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == filteredTickets.length) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: ticketProvider.hasMoreTickets
                                  ? CircularProgressIndicator(
                                      color: theme.colorScheme.primary,
                                    )
                                  : Text(
                                      'No hay más tickets para cargar',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onBackground
                                            .withOpacity(0.7),
                                      ),
                                    ),
                            ),
                          );
                        }

                        final ticket = filteredTickets[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8.0, horizontal: 16.0),
                          child: GestureDetector(
                            onTap: () => _navigateToTicketDetail(ticket),
                            child: Card(
                              color: theme.colorScheme.surface,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: TicketItem(
                                ticket: ticket,
                                onTap: () => _navigateToTicketDetail(ticket),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }

  List<ServiceTicket> _filterTickets(List<ServiceTicket> tickets) {
    return tickets.where((ticket) {
      final matchesStatus = selectedTags
          .any((tag) => tag.title == 'Todos' || ticket.status == tag.id);
      final matchesQuery = (ticket.title
              .toLowerCase()
              .contains(searchQuery.toLowerCase()) ||
          (ticket.customerName ?? '')
              .toLowerCase()
              .contains(searchQuery.toLowerCase()) ||
          ticket.id.toString().contains(searchQuery) ||
          (ticket.serviceCallDetail['itemCode']?.toString().toLowerCase() ?? '')
              .contains(searchQuery.toLowerCase()));
      return matchesStatus && matchesQuery;
    }).toList();
  }

  void _navigateToTicketDetail(ServiceTicket ticket) {
    if (ticket.status == 1) {
      Navigator.of(context)
          .push(
        MaterialPageRoute(
          builder: (context) => TicketDetailPageView(
            ticketId: ticket.id.toString(),
          ),
        ),
      )
          .then((_) {
        // Refresh tickets when returning from detail view
        _updateFilters();
      });
    } else {
      Navigator.of(context)
          .push(
        MaterialPageRoute(
          builder: (context) => TicketAcceptedProgressDetailPage(
            ticketId: ticket.id.toString(),
          ),
        ),
      )
          .then((_) {
        // Refresh tickets when returning from detail view
        _updateFilters();
      });
    }
  }
}
