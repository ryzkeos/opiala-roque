import 'package:flutter/material.dart';

import '../core/state/app_state.dart';
import '../features/catalog/catalog_screen.dart';
import '../features/profile/profile_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final nav = state.catalog;
    return ListenableBuilder(
      listenable: nav,
      builder: (context, _) {
        final can_leave = state.tab_index == 0 && !nav.can_back;
        return PopScope(
          canPop: can_leave,
          onPopInvokedWithResult: (did_pop, result) {
            if (did_pop) return;
            if (state.tab_index != 0) {
              state.go_to_tab(0);
              return;
            }
            nav.back();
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
              destinations: [
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: nav.depth > 1,
                    label: Text('${nav.depth}'),
                    child: const Icon(Icons.account_balance_outlined),
                  ),
                  selectedIcon: const Icon(Icons.account_balance_rounded),
                  label: 'Catalog',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
