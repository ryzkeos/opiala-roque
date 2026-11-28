import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../components/common/states.dart';
import '../../config/app_config.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../state/app_scope.dart';
import 'queue_forms.dart';
import '../../components/common/justify_row.dart';

class CounterPage extends StatefulWidget {
  const CounterPage({super.key});

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  final _signal = ReloadSignal();

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  Future<void> _call_next() async {
    final session = AppScope.of(context);
    final saved = await session.db.read_setting('counter_name');
    if (!mounted) return;
    Future<void> call(String counter_name) async {
      await session.db.write_setting('counter_name', counter_name);
      await session.api.post('/api/tickets/call_next', {
        'counter_name': counter_name,
      });
    }

    if (saved != null) {
      await call(saved);
    } else {
      await _set_counter(then: call);
    }
    _signal.reload();
  }

  Future<void> _set_counter({Future<void> Function(String name)? then}) async {
    final session = AppScope.of(context);
    final saved = await session.db.read_setting('counter_name');
    if (!mounted) return;
    await show_form_modal(
      context,
      title: 'Counter Name',
      specs: const [
        FieldSpec(
          'counter_name',
          'Counter Name',
          required: true,
          max_length: 40,
        ),
      ],
      initial: {'counter_name': saved ?? 'Counter 1'},
      submit_label: then == null ? 'Save Name' : 'Call Next',
      on_submit: (values) async {
        final name = values['counter_name'] as String;
        await session.db.write_setting('counter_name', name);
        await then?.call(name);
      },
    );
  }

  @override
  Widget build(BuildContext context) => AsyncView(
    signal: _signal,
    refresh_every: BOARD_REFRESH,
    load: () => AppScope.of(context).api.get('/api/queue/board'),
    builder: (context, board, reload) {
      final active = (board['my_active'] as Map?)?.cast<String, Object?>();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatGrid([
            ('People Waiting', '${board['waiting_count']}', null),
            (
              'Up Next',
              (board['up_next'] as List).firstOrNull?.toString() ?? 'None',
              null,
            ),
          ]),
          if (active != null) ...[
            const SectionHead('Current Number'),
            record_row(context, TICKETS, active, reload),
            const NoticeBanner(
              'Open the number to serve, record payment, or finish',
              icon: 'ticket',
            ),
          ],
          JustifyRow(
            justify: RowJustify.between,
            children: [
              AppButton(
                'Call Next',
                short_label: 'Next',
                icon: 'bell',
                on_press: active == null && board['waiting_count'] != 0
                    ? _call_next
                    : null,
              ),
              AppButton(
                'Walk In',
                short_label: 'Walk In',
                icon: 'plus',
                tone: ButtonTone.secondary,
                on_press: () async {
                  if (await open_ticket_form(context)) await reload();
                },
              ),
              AppButton(
                'Counter Name',
                short_label: 'Counter',
                tone: ButtonTone.secondary,
                on_press: _set_counter,
              ),
            ],
          ),
          const SectionHead("Today's Queue"),
          PagedList(
            path: '/api/tickets',
            signal: _signal,
            statuses: const ['waiting', 'skipped', 'pending', 'done'],
            empty_title: 'No Queue Numbers',
            empty_body: 'Numbers for today show up here',
            item_builder: (row_context, row, reload_list) =>
                record_row(row_context, TICKETS, row, () async {
                  await reload_list();
                  await reload();
                }),
          ),
        ],
      );
    },
  );
}
