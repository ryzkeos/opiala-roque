import 'package:flutter/material.dart';

import '../core/state/app_state.dart';
import '../features/chat/chats_screen.dart';
import '../features/collection/collection_screen.dart';
import '../features/collection/my_collection_screen.dart';
import '../features/home/home_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/shop/my_shop_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final seller = state.is_seller;
    final pages = <Widget>[
      seller ? const MyShopScreen() : const HomeScreen(),
      seller ? const MyCollectionScreen() : const CollectionScreen(),
      ChatsScreen(key: ValueKey('chats_${state.role.name}')),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(
        key: ValueKey('stack_${state.role.name}'),
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Collection',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Chat',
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
