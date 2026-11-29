import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../components/common/app_button.dart';
import '../components/common/app_dialogs.dart';
import '../components/common/dynamic_form.dart';
import '../components/common/paged_list.dart';
import '../components/common/toast.dart';
import '../state/app_scope.dart';
import 'record_config.dart';

const _LABELS = {
  'user/approve': 'Approve Account',
  'order/release': 'Release Item',
  'ticket/call': 'Call Again',
  'ticket/recall': 'Recall',
  'ticket/serve': 'Start Serving',
  'ticket/finish': 'Finish',
  'ticket/no_show': 'Mark No Show',
  'visit/start': 'Start Visit',
  'visit/not_home': 'Buyer Not Home',
  'payment/void': 'Void Payment',
};
const _SHORT_LABELS = {
  'user/approve': 'Approve',
  'order/release': 'Release',
  'ticket/call': 'Call',
  'ticket/serve': 'Serve',
  'ticket/no_show': 'No Show',
  'visit/start': 'Start',
  'visit/not_home': 'Not Home',
  'visit/reschedule': 'Move',
  'payment/void': 'Void',
};
const _DANGER = {'reject', 'cancel', 'void', 'suspend', 'no_show'};
const _OFFLINE_ACTIONS = {'visit/start', 'visit/not_home'};

String action_label(RecordConfig config, String action) =>
    _LABELS['${config.entity}/$action'] ?? label_of(action);

String action_short_label(RecordConfig config, String action) =>
    _SHORT_LABELS['${config.entity}/$action'] ?? label_of(action);

List<Transition> visible_actions(
  BuildContext context,
  RecordConfig config,
  Record record,
) {
  final session = AppScope.of(context);
  const OWNER_ONLY = {'recall', 'serve', 'finish', 'skip', 'no_show'};
  return allowed_transitions(
        config.flow,
        record['status'] as String,
        session.role!,
      )
      .where(
        (t) =>
            !(config.entity == 'ticket' &&
                session.role == Role.collector &&
                OWNER_ONLY.contains(t.action) &&
                record['served_by'] != session.user_id),
      )
      .where(
        (t) => !(config.entity == 'user' && record['id'] == session.user_id),
      )
      .toList();
}

ButtonTone action_tone(String action) => _DANGER.contains(action)
    ? ButtonTone.danger
    : action == 'approve'
    ? ButtonTone.primary
    : ButtonTone.secondary;

Future<void> run_record_action(
  BuildContext context,
  RecordConfig config,
  Record record,
  Transition transition,
  Future<void> Function() reload,
) async {
  final session = AppScope.of(context);
  final key = '${config.entity}/${transition.action}';
  final label = action_label(config, transition.action);
  final specs = <FieldSpec>[];
  final initial = <String, Object?>{};
  final option_labels = <String, Map<String, String>>{};

  switch (key) {
    case 'order/release':
      specs.add(
        const FieldSpec('received_by_name', 'Received By', required: true),
      );
      initial['received_by_name'] = record['buyer_name'];
    case 'visit/approve':
      final reply = await session.api.get('/api/users', {
        'role': 'collector',
        'status': 'active',
        'page_size': '100',
      });
      final collectors = rows_of(reply.data['items']);
      option_labels['collector_id'] = {
        for (final c in collectors) '${c['id']}': full_name(c),
      };
      specs.add(
        FieldSpec(
          'collector_id',
          'Collector',
          kind: FieldKind.choice,
          required: true,
          options: option_labels['collector_id']!.keys.toList(),
        ),
      );
      if (record['collector_id'] != null) {
        initial['collector_id'] = '${record['collector_id']}';
      }
    case 'visit/reschedule':
      specs.add(
        const FieldSpec(
          'visit_date',
          'New Visit Date',
          kind: FieldKind.date,
          required: true,
        ),
      );
    case 'remittance/approve':
      specs.addAll(const [
        FieldSpec(
          'received_centavos',
          'Cash Received',
          kind: FieldKind.money,
          required: true,
        ),
        FieldSpec('reason', 'Reason if the Amount Differs', max_length: 300),
      ]);
    case 'ticket/approve':
      specs.add(
        const FieldSpec(
          'lane',
          'Lane',
          kind: FieldKind.choice,
          required: true,
          options: TICKET_LANES,
        ),
      );
      initial['lane'] = record['lane'];
    case 'ticket/call':
      specs.add(
        const FieldSpec(
          'counter_name',
          'Counter Name',
          required: true,
          max_length: 40,
        ),
      );
      initial['counter_name'] = await session.db.read_setting('counter_name');
  }
  if (transition.needs_reason) {
    specs.add(
      const FieldSpec(
        'reason',
        'Reason',
        kind: FieldKind.multiline,
        required: true,
        max_length: 300,
      ),
    );
  }
  if (!context.mounted) return;

  var was_queued = false;
  Future<void> send(Map<String, Object?> values) async {
    final body = <String, Object?>{
      ...values,
      'expected_status': record['status'],
      if (values['collector_id'] != null)
        'collector_id': int.parse('${values['collector_id']}'),
    };
    final target =
        '${config.path}/${record['id']}/actions/${transition.action}';
    if (_OFFLINE_ACTIONS.contains(key)) {
      was_queued = !await session.sync.submit(
        target,
        body,
        '$label | ${record['code']}',
      );
    } else {
      await session.api.post(target, body);
    }
  }

  final bool is_done;
  if (specs.isEmpty) {
    is_done = await show_confirm(
      context,
      title: label,
      message: 'Do you want to continue',
      action_label: label,
      is_danger: _DANGER.contains(transition.action),
    );
    if (is_done) await send({});
  } else {
    is_done = await show_form_modal(
      context,
      title: label,
      specs: specs,
      submit_label: label,
      initial: initial,
      option_labels: option_labels,
      tone: action_tone(transition.action),
      on_submit: send,
    );
  }
  if (!is_done) return;
  if (context.mounted) {
    show_toast(
      context,
      was_queued ? 'Saved on this device. It will send later' : 'Saved',
    );
  }
  await reload();
}
