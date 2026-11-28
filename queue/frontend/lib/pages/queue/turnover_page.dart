import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../state/app_scope.dart';
import '../../components/common/justify_row.dart';

class TurnoverPage extends StatefulWidget {
  const TurnoverPage({super.key});

  @override
  State<TurnoverPage> createState() => _TurnoverPageState();
}

class _TurnoverPageState extends State<TurnoverPage> {
  final _signal = ReloadSignal();

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AsyncView(
        signal: _signal,
        load: () => AppScope.of(context).api.get('/api/remittances/summary'),
        builder: (context, summary, reload) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatGrid([
              (
                'Verified Cash to Turn Over',
                format_money(summary['ready_centavos']),
                null,
              ),
              (
                'Cash Waiting for Verification',
                format_money(summary['unverified_centavos']),
                null,
              ),
            ]),
            JustifyRow(
              justify: RowJustify.between,
              children: [
                AppButton(
                  'Turn Over Cash',
                  icon: 'cash',
                  on_press: summary['ready_count'] == 0
                      ? null
                      : () async {
                          final api = AppScope.of(context).api;
                          final is_saved = await show_form_modal(
                            context,
                            title: 'Turn Over Cash',
                            specs: REMITTANCE_FIELDS,
                            submit_label: 'Send for Review',
                            on_submit: (values) =>
                                api.post('/api/remittances', values),
                          );
                          if (is_saved) _signal.reload();
                        },
                ),
              ],
            ),
          ],
        ),
      ),
      const SectionHead('Turnover Records'),
      RecordList(TURNOVERS, signal: _signal),
    ],
  );
}
