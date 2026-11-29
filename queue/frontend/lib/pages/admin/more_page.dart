import 'package:flutter/material.dart';

import '../../components/common/app_icon.dart';
import '../../components/common/layout.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import 'audit_page.dart';
import 'reports_page.dart';
import 'settings_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final links = <(String, String, Widget)>[
      ('Queue Numbers', 'ticket', RecordListPage(TICKETS)),
      ('Visits', 'map', RecordListPage(VISITS)),
      ('Orders', 'box', RecordListPage(ORDERS)),
      ('Payments', 'receipt', RecordListPage(PAYMENTS)),
      ('Cash Turnovers', 'cash', RecordListPage(TURNOVERS)),
      ('Reports', 'chart', const ReportsPage()),
      ('Audit Log', 'shield', const AuditPage()),
      ('Settings', 'settings', const SettingsPage()),
    ];
    return Column(
      children: [
        for (final (label, icon, page) in links)
          ListRow(
            leading: AppIcon(icon),
            title: label,
            actions: const [AppIcon('chevron_right')],
            on_tap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => page)),
          ),
      ],
    );
  }
}
