import 'package:flutter/material.dart';
import 'package:tsmobile/features/main/screens/chat/chat_screen.dart';
import 'package:tsmobile/features/main/screens/listTickets/detail_ticket_accept_decline_view.dart';
import 'package:tsmobile/features/main/screens/menuBottom/configurations/profile_user.dart';
import 'package:tsmobile/features/main/screens/menuBottom/tabs_page.dart';
import 'package:tsmobile/widgets/parts_inventory/parts_inventory.dart';

import '../screens/listTickets/ticket_accepted_progress.dart';

class MainRouter {
  static Map<String, Widget Function(BuildContext)> getRoutes() {
    final Map<String, Widget Function(BuildContext)> routes = {};
    routes.addAll({
      TabsPage.route: (BuildContext context) => const TabsPage(),
      ProfileUser.route: (BuildContext context) => const ProfileUser(),
      TicketDetailPageView.route: (BuildContext context) =>
          const TicketDetailPageView(),
      TicketAcceptedProgressDetailPage.route: (BuildContext context) =>
          const TicketAcceptedProgressDetailPage(),
      ChatScreen.route: (BuildContext context) => ChatScreen(),
      PartsInventory.route: (BuildContext context) => const PartsInventory(),
    });

    return routes;
  }
}
