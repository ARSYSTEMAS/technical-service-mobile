import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsmobile/features/main/screens/location_card.dart';
import 'package:flutter/material.dart';
import 'package:tsmobile/features/main/screens/listTickets/list_tickets_page.dart';
import 'package:tsmobile/features/main/screens/notifications_screen.dart';
import 'package:tsmobile/features/main/screens/listTickets/ticket_accepted_progress.dart';
import 'package:tsmobile/models/ticket_model.dart';
import 'package:tsmobile/models/auth_model.dart';
import 'package:tsmobile/models/visit_model.dart';
import 'package:tsmobile/providers/user_provider.dart';
import 'package:tsmobile/theme/tema.dart';
import 'package:tsmobile/widgets/home/card_preview_list.dart';
import '../../../../../widgets/index.dart';
import 'package:http/http.dart' as http;

class HomeScreen extends StatefulWidget {
  static const String route = 'main-tabs-route';
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? userName;
  String? userEmail;
  User? user;
  @override
  void initState() {
    super.initState();
    main();
  }

  void main() async {
    final userService = UserProvider();
    await userService.obatinUserData();
    if (!mounted) return;
    setState(() {
      user = userService.user;
    });
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
    return user == null
        ? Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
          )
        : Scaffold(
            key: _scaffoldKey,
            backgroundColor: Theme.of(context).colorScheme.background,
            appBar: CustomAppBar(
              actions: [
                IconButton(
                  icon: Icon(
                    Icons.notifications,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NotificationListScreen(),
                        ));
                  },
                ),
              ],
              leading: IconButton(
                icon:
                    Image.asset('assets/images/android-chrome-192x192new.png'),
                color: Theme.of(context).colorScheme.onPrimary,
                onPressed: () {},
              ),
            ),
            body: SingleChildScrollView(
              child: Container(
                color: Theme.of(context).colorScheme.background,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user!.name,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onBackground,
                          ),
                    ),
                    Text(
                      user!.nameComercial,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onBackground,
                          ),
                    ),
                    const SizedBox(height: 31),
                    Text(
                      'Ubicación Actual',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onBackground,
                          ),
                    ),
                    const SizedBox(height: 10),
                    LocationCard(),
                    const SizedBox(height: 31),
                    Text(
                      'Servicios',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onBackground,
                          ),
                    ),
                    const SizedBox(height: 16),
                    _ListCourt(user: user),
                    const SizedBox(height: 40),
                    Text(
                      'Servicios programados',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onBackground,
                          ),
                    ),
                    const SizedBox(height: 20),
                    const _ListScheduleReservationItems(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
  }
}

class _ListCourt extends StatelessWidget {
  final dynamic user;

  const _ListCourt({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final List<Ticket> tickets = [
      Ticket(
          id: '1',
          title: 'Problema con la conexión',
          description: 'No puedo conectar a internet.'),
      Ticket(
          id: '2',
          title: 'Error en la aplicación',
          description: 'La aplicación se cierra inesperadamente.'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          CardPreview(
            imageUrl: 'assets/images/air-conditioning.png',
            name: 'Nuevos',
            type: '',
            rainyPercentage: user.ntickets.toString(),
            image: 'assets/images/call-service2.png',
            gradientColors: [
              Theme.of(context).colorScheme.primary.withOpacity(0.1),
              Theme.of(context).colorScheme.primary.withOpacity(0.2),
            ],
            onTap: () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TicketsListFiltered(),
                  ));
            },
          ),
          const SizedBox(width: 20),
          CardPreview(
            imageUrl: 'assets/images/settings.png',
            name: 'En proceso',
            type: '',
            rainyPercentage: user.ntickets.toString(),
            image: 'assets/images/court1.png',
            gradientColors: [
              Theme.of(context).colorScheme.secondary.withOpacity(0.1),
              Theme.of(context).colorScheme.secondary.withOpacity(0.2),
            ],
            onTap: () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TicketsListFiltered(),
                  ));
            },
          ),
          const SizedBox(width: 20),
          CardPreview(
            imageUrl: 'assets/images/inspection.png',
            name: 'Histórico',
            type: '',
            rainyPercentage: '15',
            image: 'assets/images/court1.png',
            gradientColors: [
              Theme.of(context).colorScheme.tertiary.withOpacity(0.1),
              Theme.of(context).colorScheme.tertiary.withOpacity(0.2),
            ],
            onTap: () {
              Navigator.pushNamed(context, TicketsListFiltered.route);
            },
          ),
        ],
      ),
    );
  }
}

class _ListScheduleReservationItems extends StatefulWidget {
  const _ListScheduleReservationItems();

  @override
  State<_ListScheduleReservationItems> createState() =>
      _ListScheduleReservationItemsState();
}

class _ListScheduleReservationItemsState
    extends State<_ListScheduleReservationItems> {
  Future<List<Visit>>? _visitsFuture;

  @override
  void initState() {
    super.initState();
    _visitsFuture = fetchVisitsByTicket();
  }

  Future<List<Visit>> fetchVisitsByTicket() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');
    final response = await http.get(
      Uri.parse('${dotenv.env['API_URL']}technical-visits?sort=visit_date'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      List<dynamic> visitsData = json.decode(response.body)['data'];
      if (visitsData.isEmpty) {
        return [];
      }
      return visitsData
          .map<Visit>(
              (dynamic item) => Visit.fromJson(item as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Failed to load visits');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Visit>>(
      future: _visitsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text(
              'No hay servicios programados',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onBackground,
                  ),
            ),
          );
        } else {
          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final visit = snapshot.data![index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  title: Text(
                    visit.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                  subtitle: Text(
                    'Fecha: ${DateFormat('dd/MM/yyyy').format(visit.visitDate)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      Icons.arrow_forward_ios,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              TicketAcceptedProgressDetailPage(),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        }
      },
    );
  }
}

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.elevation = 2.0,
  });

  final Widget? title;
  final Widget? leading;
  final double elevation;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: elevation,
      child: AppBar(
        automaticallyImplyLeading: true,
        centerTitle: false,
        leading: leading,
        elevation: 0.0,
        toolbarHeight: 64,
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            Text(
              'Inicio',
              style: TextStyle(color: Colors.white),
            )
          ],
        ),
        backgroundColor: Colors.transparent,
        actions: actions,
        flexibleSpace: Container(
          height: 200,
          alignment: Alignment.bottomLeft,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.bottomRight,
              stops: [
                0.1,
                1.0,
              ],
              colors: [
                Color(0xff051937),
                Color(0XFF131314),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
