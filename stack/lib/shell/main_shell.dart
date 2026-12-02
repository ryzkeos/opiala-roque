import 'package:flutter/material.dart';

import '../core/state/app_state.dart';
import '../features/catalog/catalog_screen.dart';
import '../features/profile/profile_screen.dart';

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
          children: const [CatalogScreen(), ProfileScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: state.tab_index,
          onDestinationSelected: state.go_to_tab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.account_balance_outlined),
              selectedIcon: Icon(Icons.account_balance_rounded),
              label: 'Catalog',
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
