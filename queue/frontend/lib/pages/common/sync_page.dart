import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_dialogs.dart';
import '../../components/common/layout.dart';
import '../../components/common/states.dart';
import '../../services/local_db.dart';
import '../../state/app_scope.dart';
import '../../components/common/justify_row.dart';

class SyncPage extends StatelessWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return DetailScaffold(
      title: 'Waiting to Send',
      children: [
        const NoticeBanner(
          'These records are only on this device until they are sent',
          icon: 'offline',
        ),
        JustifyRow(
          justify: RowJustify.between,
          children: [
            AppButton(
              'Send Now',
              icon: 'refresh',
              on_press: session.sync.flush,
            ),
          ],
        ),
        FutureBuilder<List<OutboxRecord>>(
          future: session.db.pending(session.user_id ?? 0),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ErrorState(
                message: 'The saved records could not be read',
                on_retry: session.sync.refresh_count,
              );
            }
            final records = snapshot.data;
            if (records == null) return const Skeleton(rows: 3);
            if (records.isEmpty) {
              return const EmptyState(
                title: 'All Records Sent',
                body: 'Nothing is waiting on this device',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final record in records) ...[
                  ListRow(
                    title: record.summary,
                    subtitle: format_date_time(record.created_at),
                    status: record.last_error == null ? 'waiting' : 'rejected',
                  ),
                  if (record.last_error != null) ...[
                    NoticeBanner(record.last_error!),
                    JustifyRow(
                      justify: RowJustify.between,
                      children: [
                        AppButton(
                          'Try Again',
                          short_label: 'Retry',
                          tone: ButtonTone.secondary,
                          on_press: () async {
                            await session.db.retry(record.id);
                            await session.sync.flush();
                          },
                        ),
                        AppButton(
                          'Discard',
                          tone: ButtonTone.danger,
                          on_press: () async {
                            final is_confirmed = await show_confirm(
                              context,
                              title: 'Discard Record',
                              message: 'This deletes the only copy. Tell the admin first if money was received',
                              action_label: 'Discard Record',
                              is_danger: true,
                            );
                            if (!is_confirmed) return;
                            await session.db.remove(record.id);
                            await session.sync.refresh_count();
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
