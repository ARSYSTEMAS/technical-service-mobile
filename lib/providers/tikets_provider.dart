import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/models/tickets_model.dart';
import 'package:tsmobile/services/service_ticket_service.dart';
import 'package:tsmobile/services/tecnical_visitis_service.dart';
import 'package:http/http.dart' as http;

class TicketProvider with ChangeNotifier {
  List<ServiceTicket> _tickets = [];
  ServiceTicket? _ticketInfo;
  bool _isLoading = false;
  final TicketService _ticketService = TicketService();
  int _currentPage = 1;
  bool _hasMore = true;
  bool get hasMore => _hasMore;
  bool get hasMoreTickets => _hasMore;
  int get currentPage => _currentPage;
  List<ServiceTicket> get tickets => _tickets;
  ServiceTicket? get ticketInfo => _ticketInfo;
  bool get isLoading => _isLoading;
  Timer? _debounce;

  Future<void> loadTickets(
      {int page = 1, String query = '', int? status}) async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response =
          await _ticketService.fetchServiceTickets(page, status: status);

      if (response.isNotEmpty) {
        if (page == 1) {
          _tickets = response;
        } else {
          // Check for duplicates before adding new tickets
          final Set<int> existingIds = _tickets.map((t) => t.id).toSet();
          final List<ServiceTicket> newTickets = response
              .where((ticket) => !existingIds.contains(ticket.id))
              .toList();
          _tickets.addAll(newTickets);
        }
        _currentPage = page;
        // Set hasMore based on whether we received a full page of results
        _hasMore = response.length >= 20;
      } else {
        _hasMore = false;
      }
    } catch (e) {
      print('Error loading tickets: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void resetPagination() {
    _currentPage = 1;
    _tickets.clear();
    _hasMore = true;
    notifyListeners();
  }

  Future<void> refreshTickets() async {
    _currentPage = 1;
    _tickets.clear();
    _hasMore = true;
    await loadTickets(page: _currentPage);
  }

  Future<void> loadMoreTickets() async {
    if (_hasMore) {
      await loadTickets(page: _currentPage + 1);
    }
  }

  Future<void> loadTicketById(String id) async {
    _isLoading = true;

    try {
      // Obtener el ticket como un objeto ServiceTicket
      ServiceTicket ticket = await _ticketService.fetchServiceTicketById(id);
      _ticketInfo = ticket;
      notifyListeners();
    } catch (e) {
      print('Error al cargar el ticket: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchTicketByTag(String searchQuery, String filter) async {
    _isLoading = true;

    try {
      // Obtener el ticket como un objeto ServiceTicket
      ServiceTicket ticket =
          await _ticketService.fetchServiceTicketById(searchQuery);
      _ticketInfo = ticket;
      notifyListeners();
    } catch (e) {
      print('Error al cargar el ticket: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTicket(
      ServiceTicket ticket, Map<String, dynamic> data) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      if (token != null) {
        final response = await _ticketService.updateTickets(
            ticket.id.toString(),
            {
              'status': data['status'],
              'meta': {
                'additional_notes': data['additional_notes'],
              }
            },
            token);

        if (data['status'] != 3) {
          final Map<String, dynamic> dataVisit = {
            'visit_date': data['start_date'],
            'title': data['additional_notes'],
            'ticket_id': ticket.id.toString()
          };
          try {
            final visistService = VisitService();
            await visistService.sendDataVisit(dataVisit, []);

            loadTicketById(ticket.id
                .toString()); // Update the list of tickets after updating a ticket
          } catch (err) {
            print('Error al actualizar el ticket: $err');
          }
        }
      }
    } catch (e) {
      print('Error al actualizar el ticket: $e');
    }
  }

  void acceptTicket(ServiceTicket ticket) {
    updateTicket(ticket, {
      'status': 'Accepted',
    });
  }

  void rejectTicket(ServiceTicket ticket) {
    updateTicket(ticket, {
      'status': 'Rejected',
    });
  }

  void searchTickets(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 4), () {
      loadTickets(query: query);
    });
  }

  Future<List<ServiceTicket>> fetchTicketsFromApi(
      int page, String query) async {
    final url =
        '${dotenv.env['API_URL']}tickets?filter[title]=$query&page=$page';
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List;
      return data.map((json) => ServiceTicket.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load tickets');
    }
  }

  Future<List<ServiceTicket>> searchTicketsFromApi(
      int page, String query) async {
    final url =
        '${dotenv.env['API_URL']}tickets?filter[title]=$query&page=$page';
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List;
      return data.map((json) => ServiceTicket.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load tickets');
    }
  }
}
