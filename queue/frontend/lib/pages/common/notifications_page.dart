import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../state/app_scope.dart';
import '../../components/common/justify_row.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _signal = ReloadSignal();

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final configs = {
      'user': ACCOUNTS,
      'order': ORDERS,
      'ticket': TICKETS,
      'visit': VISITS,
      'payment': PAYMENTS,
      'remittance': TURNOVERS,
    };
    return DetailScaffold(
      title: 'Notifications',
      children: [
        JustifyRow(
          justify: RowJustify.between,
          children: [
            AppButton(
              'Mark All as Read',
              tone: ButtonTone.secondary,
              on_press: () async {
                await session.api.post('/api/notifications/read_all');
                _signal.reload();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        PagedList(
          path: '/api/notifications',
          signal: _signal,
          is_searchable: false,
          empty_title: 'No Notifications',
          item_builder: (row_context, row, _) {
            final entity = row['entity'] as String?;
            final can_open =
                configs.containsKey(entity) &&
                (entity != 'user' || session.role == Role.admin);
            return ListRow(
              title: '${row['title']}',
              subtitle:
                  '${row['body']} | ${format_date_time(row['created_at'])}',
              status: row['read_at'] == null ? 'new' : null,
              on_tap: can_open
                  ? () => open_record(
                      row_context,
                      configs[entity]!,
                      row['entity_id'] as int,
                    )
                  : null,
            );
          },
        ),
      ],
    );
  }
}
