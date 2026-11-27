import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/async_view.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../config/app_config.dart';
import '../../state/app_scope.dart';
import 'approvals_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => AsyncView(
    refresh_every: BOARD_REFRESH,
    load: () => AppScope.of(context).api.get('/api/admin/dashboard'),
    builder: (context, data, reload) {
      final pending = data['pending'] as Map;
      final cash = rows_of(data['cash_with_collectors']);
      final tickets = rows_of(data['tickets_today']);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHead('Waiting for Approval'),
          StatGrid([
            for (final queue in APPROVAL_QUEUES.entries)
              (
                queue.value.$1,
                '${pending[queue.key]}',
                () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DetailScaffold(
                        title: 'Approvals',
                        children: [ApprovalsPage(initial: queue.key)],
                      ),
                    ),
                  );
                  await reload();
                },
              ),
          ]),
          const SectionHead('Money'),
          StatGrid([
            (
              'Collected Today',
              format_money(data['collected_today_centavos']),
              null,
            ),
            (
              'Still to Collect',
              format_money(data['receivable_centavos']),
              null,
            ),
            ('Low Stock Items', '${data['low_stock_items']}', null),
          ]),
          if (cash.isNotEmpty) ...[
            const SectionHead('Cash With Collectors'),
            for (final row in cash)
              ListRow(
                title: '${row['collector_name']}',
                value: format_money(row['amount_centavos']),
              ),
          ],
          if (tickets.isNotEmpty) ...[
            const SectionHead("Today's Queue"),
            StatGrid([
              for (final row in tickets)
                (label_of(row['status'] as String?), '${row['total']}', null),
            ]),
          ],
        ],
      );
    },
  );
}
