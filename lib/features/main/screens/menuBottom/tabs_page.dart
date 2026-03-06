import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/features/main/screens/calendar/calendar_services.dart';
import 'package:tsmobile/features/main/screens/listTickets/list_tickets_page.dart';
import 'package:tsmobile/features/main/screens/menuBottom/configurations/profile_user.dart';

import '../../constant/image.constant.dart';

class TabsPage extends StatelessWidget {
  const TabsPage({Key? key}) : super(key: key);

  static const String route = 'home-tabs-route';

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => _NavigationModel(),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: const _Pages(),
        bottomNavigationBar: const _Navigation(),
      ),
    );
  }
}

class _Navigation extends StatelessWidget {
  const _Navigation({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final navegationModel = Provider.of<_NavigationModel>(context);
    return BottomNavigationBar(
      backgroundColor:
          Theme.of(context).bottomNavigationBarTheme.backgroundColor,
      selectedItemColor:
          Theme.of(context).bottomNavigationBarTheme.selectedItemColor,
      unselectedItemColor:
          Theme.of(context).bottomNavigationBarTheme.unselectedItemColor,
      selectedLabelStyle:
          Theme.of(context).bottomNavigationBarTheme.selectedLabelStyle,
      unselectedLabelStyle:
          Theme.of(context).bottomNavigationBarTheme.unselectedLabelStyle,
      type: Theme.of(context).bottomNavigationBarTheme.type,
      currentIndex: navegationModel.paginaActual,
      onTap: (i) => navegationModel.paginaActual = i,
      items: [
        BottomNavigationBarItem(
          icon: Icon(
            Icons.confirmation_number_outlined,
            color: navegationModel.paginaActual == 0
                ? Theme.of(context).bottomNavigationBarTheme.selectedItemColor
                : Theme.of(context)
                    .bottomNavigationBarTheme
                    .unselectedItemColor,
          ),
          label: 'Tickets',
        ),
        BottomNavigationBarItem(
          icon: SvgPicture.asset(
            ImageConstant.imgCalendar,
            color: navegationModel.paginaActual == 1
                ? Theme.of(context).bottomNavigationBarTheme.selectedItemColor
                : Theme.of(context)
                    .bottomNavigationBarTheme
                    .unselectedItemColor,
          ),
          label: 'Calendario',
        ),
        BottomNavigationBarItem(
          icon: SvgPicture.asset(
            ImageConstant.imgUser,
            color: navegationModel.paginaActual == 2
                ? Theme.of(context).bottomNavigationBarTheme.selectedItemColor
                : Theme.of(context)
                    .bottomNavigationBarTheme
                    .unselectedItemColor,
          ),
          label: 'Perfil',
        ),
      ],
    );
  }
}

class _Pages extends StatelessWidget {
  const _Pages({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final navegationController = Provider.of<_NavigationModel>(context);
    return PageView(
      controller: navegationController.pageController,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const TicketsListFiltered(),
        const CalendarScreen(),
        const ProfileUser(),
      ],
    );
  }
}

class _NavigationModel with ChangeNotifier {
  final PageController _pageController = PageController();
  int _paginaActual = 0;

  int get paginaActual => _paginaActual;

  set paginaActual(int valor) {
    if (valor >= 0 && valor <= 2) {
      // Ensure index is valid
      _paginaActual = valor;
      _pageController.animateToPage(
        valor,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
      notifyListeners();
    }
  }

  PageController get pageController => _pageController;
}
