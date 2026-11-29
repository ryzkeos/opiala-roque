import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_dialogs.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../../components/common/justify_row.dart';

class AuditPage extends StatelessWidget {
  const AuditPage({super.key});

  Future<void> _verify(BuildContext context) async {
    final result = (await AppScope.of(context).api
        .get('/api/admin/audit/verify'));
    if (!context.mounted) return;
    final data = result.data;
    await show_text_modal(context, 'Audit Check', [
      if (result.cached_at != null)
        'This is a saved result. Connect to run a new check.'
      else if (data['is_valid'] == true)
        'No change was found in ${data['checked']} entries.'
      else
        'A change was found at entry ${data['broken_at']}. Check your backups.',
    ]);
  }

  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: 'Audit Log',
    children: [
      JustifyRow(
        justify: RowJustify.between,
        children: [
          AppButton(
            'Check for Tampering',
            icon: 'shield',
            on_press: () => _verify(context),
          ),
        ],
      ),
      const SizedBox(height: Spacing.MD),
      PagedList(
        path: '/api/admin/audit',
        item_builder: (row_context, row, _) => ListRow(
          title:
              '${label_of(row['action'] as String?)} ${label_of(row['entity'] as String?)} ${row['entity_id'] ?? ''}',
          subtitle:
              '${row['actor_name'] ?? 'System'} | ${format_date_time(row['created_at'])}',
          status: row['to_status'] as String?,
          on_tap: row['details'] == null
              ? null
              : () => show_text_modal(row_context, 'Entry Details', [
                  '${row['details']}',
                ]),
        ),
      ),
    ],
  );
}
