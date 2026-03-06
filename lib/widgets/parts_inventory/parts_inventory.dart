import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/models/spare_part_model.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PartsInventory extends StatefulWidget {
  const PartsInventory({super.key});
  static const String route = 'parts_inventory';

  @override
  State<PartsInventory> createState() => _PartsInventoryState();
}

class _PartsInventoryState extends State<PartsInventory> {
  List<SparePart> allParts = [];
  bool isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _isLastPage = false;
  String _searchQuery = '';

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchParts();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 20 &&
        !_isLoadingMore &&
        !_isLastPage) {
      _fetchMoreParts();
    }
  }

  Future<void> _fetchParts({String search = '', int page = 1}) async {
    if (page == 1) {
      setState(() {
        isLoading = true;
        _currentPage = 1;
        _isLastPage = false;
        allParts = [];
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      final url = Uri.parse('${dotenv.env['API_URL']}spares').replace(
        queryParameters: {
          'page': page.toString(),
          if (search.isNotEmpty) 'search': search,
        },
      );

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          "Accept": "application/json",
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> partsData = data['data'];
        final List<SparePart> fetchedParts =
            partsData.map((e) => SparePart.fromJson(e)).toList();

        setState(() {
          if (page == 1) {
            allParts = fetchedParts;
          } else {
            allParts.addAll(fetchedParts);
          }
          _isLastPage = data['next_page_url'] == null;
          isLoading = false;
          _isLoadingMore = false;
        });
      } else {
        throw Exception('Error fetching parts');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        _isLoadingMore = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar repuestos: $e')),
        );
      }
    }
  }

  void _fetchMoreParts() {
    _currentPage++;
    _fetchParts(search: _searchQuery, page: _currentPage);
  }

  Timer? _debounce;
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchQuery = query;
      _fetchParts(search: query, page: 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.primary,
        title: Text('Inventario de Repuestos',
            style: AppStyle.txtPoppinsSemiBold18White),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: colorScheme.onPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Buscador
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o código...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                  ),
                ),
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest,
              ),
            ),
          ),

          // Lista de Productos
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => _fetchParts(search: _searchQuery, page: 1),
                    child: allParts.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.search_off,
                                      size: 64, color: Colors.grey),
                                  const SizedBox(height: 16),
                                  const Text('No se encontraron resultados',
                                      style: TextStyle(
                                          fontSize: 16, color: Colors.grey)),
                                  if (_searchQuery.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        _onSearchChanged('');
                                      },
                                      child: const Text('Limpiar búsqueda'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount:
                                allParts.length + (_isLoadingMore ? 1 : 0),
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              if (index == allParts.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                      child: CircularProgressIndicator()),
                                );
                              }
                              final part = allParts[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  part.itemName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text('Código: ${part.itemCode}'),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade100,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    part.stock > 0 ? 'Disponible' : 'Sin Stock',
                                    style: TextStyle(
                                      color: Color(0xff15C993),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
