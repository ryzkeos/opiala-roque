import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../components/common/layout.dart';
import '../components/navigation/app_shell.dart';
import '../resources/record_config.dart';
import '../resources/record_pages.dart';
import 'admin/approvals_page.dart';
import 'admin/dashboard_page.dart';
import 'admin/more_page.dart';
import 'admin/people_page.dart';
import 'items/catalog_page.dart';
import 'queue/board_page.dart';
import 'queue/counter_page.dart';
import 'queue/turnover_page.dart';
import 'queue/visit_route_page.dart';

class RoleHome extends StatelessWidget {
  const RoleHome({super.key, required this.role});
  final Role role;

  List<ShellTab> _tabs() => switch (role) {
    Role.admin => [
      ShellTab('Overview', 'home', (_) => const DashboardPage()),
      ShellTab('Approvals', 'check', (_) => const ApprovalsPage()),
      ShellTab('Items', 'box', (_) => const CatalogPage()),
      ShellTab('People', 'users', (_) => const PeoplePage()),
      ShellTab('More', 'more', (_) => const MorePage()),
    ],
    Role.collector => [
      ShellTab('Counter', 'ticket', (_) => const CounterPage()),
      ShellTab('Visits', 'map', (_) => const VisitRoutePage()),
      ShellTab('Orders', 'box', (_) => RecordList(ORDERS)),
      ShellTab('Payments', 'receipt', (_) => RecordList(PAYMENTS)),
      ShellTab('Cash', 'cash', (_) => const TurnoverPage()),
    ],
    Role.payer => [
      ShellTab('Queue', 'ticket', (_) => const BoardPage()),
      ShellTab('Shop', 'box', (_) => const CatalogPage()),
      ShellTab('Orders', 'receipt', (_) => RecordList(ORDERS)),
      ShellTab('Records', 'more', (_) => const _PayerRecords()),
    ],
  };

  @override
  Widget build(BuildContext context) => AppShell(tabs: _tabs());
}

class _PayerRecords extends StatelessWidget {
  const _PayerRecords();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final config in [PAYMENTS, VISITS, TICKETS])
        ListRow(
          title: config.plural,
          on_tap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => RecordListPage(config)),
          ),
        ),
    ],
  );
}
