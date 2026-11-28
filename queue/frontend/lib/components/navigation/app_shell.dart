import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../pages/common/notifications_page.dart';
import '../../pages/common/sync_page.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../common/app_button.dart';
import '../common/app_icon.dart';
import '../common/layout.dart';
import 'profile_menu.dart';

class ShellTab {
  const ShellTab(this.label, this.icon, this.builder);
  final String label;
  final String icon;
  final WidgetBuilder builder;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.tabs});
  final List<ShellTab> tabs;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  Future<void> _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final is_wide = MediaQuery.of(context).size.width >= Sizes.WIDE_BREAKPOINT;
    final is_dark = Theme.of(context).brightness == Brightness.dark;
    final tab = widget.tabs[_index];
    final body = PageBody(
      key: ValueKey(tab.label),
      children: [
        PageHead(title: tab.label),
        tab.builder(context),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.LG,
                vertical: Spacing.SM,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.of(context).border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      session.shop_name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (session.role == Role.collector)
                    AppIconButton(
                      'offline',
                      label: 'Waiting to Send',
                      badge: session.sync.pending_count,
                      on_press: () => _open(const SyncPage()),
                    ),
                  AppIconButton(
                    'bell',
                    label: 'Notifications',
                    on_press: () => _open(const NotificationsPage()),
                  ),
                  AppIconButton(
                    is_dark ? 'sun' : 'moon',
                    label: is_dark ? 'Use Light Theme' : 'Use Dark Theme',
                    on_press: () => session.set_theme(
                      is_dark ? ThemeMode.light : ThemeMode.dark,
                    ),
                  ),
                  const ProfileMenu(),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  if (is_wide)
                    NavigationRail(
                      selectedIndex: _index,
                      labelType: NavigationRailLabelType.all,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      destinations: [
                        for (final item in widget.tabs)
                          NavigationRailDestination(
                            icon: AppIcon(item.icon),
                            label: Text(item.label),
                          ),
                      ],
                    ),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: is_wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final item in widget.tabs)
                  NavigationDestination(
                    icon: AppIcon(item.icon),
                    label: item.label,
                  ),
              ],
            ),
    );
  }
}
