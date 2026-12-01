import 'package:flutter/material.dart';

import '../core/state/app_state.dart';
import '../features/lines/lines_screen.dart';
import '../features/market/market_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/selling/selling_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return PopScope(
      canPop: state.tab_index == 0,
      onPopInvokedWithResult: (did_pop, result) {
        if (!did_pop) state.go_to_tab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          key: ValueKey('shell_${state.user?.id}'),
          index: state.tab_index,
          children: const [
            MarketScreen(),
            LinesScreen(),
            SellingScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: state.tab_index,
          onDestinationSelected: state.go_to_tab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront_rounded),
              label: 'Market',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_2_outlined),
              selectedIcon: Icon(Icons.groups_2_rounded),
              label: 'Lines',
            ),
            NavigationDestination(
              icon: Icon(Icons.sell_outlined),
              selectedIcon: Icon(Icons.sell_rounded),
              label: 'Selling',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
