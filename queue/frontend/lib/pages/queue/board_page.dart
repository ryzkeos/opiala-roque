import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/layout.dart';
import '../../components/common/states.dart';
import '../../config/app_config.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import 'queue_forms.dart';
import '../../components/common/justify_row.dart';

class BoardPage extends StatelessWidget {
  const BoardPage({super.key});

  @override
  Widget build(BuildContext context) => AsyncView(
    refresh_every: BOARD_REFRESH,
    load: () => AppScope.of(context).api.get('/api/queue/board'),
    builder: (context, board, reload) {
      final mine = (board['my_ticket'] as Map?)?.cast<String, Object?>();
      final serving = board['serving'] as List? ?? const [];
      final up_next = board['up_next'] as List? ?? const [];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (board['queue_open'] != true)
            const NoticeBanner('The queue is closed right now'),
          if (mine != null) ...[
            _MyTicket(mine),
            JustifyRow(
              children: [
                AppButton(
                  'View My Ticket',
                  tone: ButtonTone.secondary,
                  on_press: () async {
                    await open_record(context, TICKETS, mine['id'] as int);
                    await reload();
                  },
                ),
              ],
            ),
          ] else
            JustifyRow(
              children: [
                AppButton(
                  'Get Queue Number',
                  icon: 'ticket',
                  on_press: board['queue_open'] == true
                      ? () async {
                          if (await open_ticket_form(context)) {
                            await reload();
                          }
                        }
                      : null,
                ),
              ],
            ),
          const SizedBox(height: Spacing.LG),
          StatGrid([
            ('People Waiting', '${board['waiting_count']}', null),
            (
              'Wait for a New Number',
              '${board['new_ticket_wait_minutes']} min',
              null,
            ),
          ]),
          const SectionHead('Now Serving'),
          if (serving.isEmpty)
            const EmptyState(
              title: 'No One Yet',
              body: 'Called numbers show up here',
              icon: 'ticket',
            ),
          for (final entry in serving.cast<Map<Object?, Object?>>())
            ListRow(
              title: '${entry['label']}',
              subtitle: '${entry['counter_name'] ?? ''}',
              status: entry['status'] as String?,
            ),
          if (up_next.isNotEmpty) ...[
            const SectionHead('Up Next'),
            FillGrid(
              min_width: Sizes.SEGMENT_BASIS,
              children: [for (final label in up_next) QueueChip('$label')],
            ),
          ],
        ],
      );
    },
  );
}

class QueueChip extends StatelessWidget {
  const QueueChip(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: Sizes.TOUCH_TARGET),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.of(context).border),
      borderRadius: BorderRadius.circular(Radii.MEDIUM),
    ),
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

class _MyTicket extends StatelessWidget {
  const _MyTicket(this.ticket);
  final Record ticket;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final status = ticket['status'] as String;
    final position = ticket['position'];
    final message = switch (status) {
      'pending' => 'Waiting for admin approval',
      'waiting' =>
        position == 1
            ? 'You are next'
            : 'Place $position in line, about ${ticket['estimated_wait_minutes']} min',
      'called' => 'Go to ${ticket['counter_name']} now',
      'serving' => 'You are being served',
      'skipped' => 'You were skipped. Go to the counter',
      _ => label_of(status),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.SM),
      padding: const EdgeInsets.all(Spacing.XL),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.accent, width: 2),
        borderRadius: BorderRadius.circular(Radii.LARGE),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          children: [
            Text('Your Number', style: Theme.of(context).textTheme.bodySmall),
            FittedBox(
              child: Text(
                '${ticket['label']}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontSize: 56),
              ),
            ),
            StatusTag(status),
            const SizedBox(height: Spacing.SM),
            Text(format_text(message), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
