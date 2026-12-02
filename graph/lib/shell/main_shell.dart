import 'package:flutter/material.dart';

import '../core/state/app_state.dart';
import '../features/home/home_screen.dart';
import '../features/map/map_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/sellers/sellers_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    const pages = <Widget>[
      HomeScreen(),
      MapScreen(),
      SellersScreen(),
      ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(
        key: ValueKey('stack_${state.user?.id}'),
        index: state.tab_index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: state.tab_index,
        onDestinationSelected: state.go_to_tab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Sellers',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
