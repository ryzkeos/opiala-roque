import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/date_field.dart';
import '../../components/common/async_view.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../components/common/toast.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../../components/common/justify_row.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _from = iso_day(DateTime.now());
  String _to = iso_day(DateTime.now());

  void _set_date(bool is_from, String? date) {
    if (date == null) return;
    setState(() {
      if (is_from) {
        _from = date;
        if (_to.compareTo(_from) < 0) _to = _from;
      } else {
        _to = date;
        if (_to.compareTo(_from) < 0) _from = _to;
      }
    });
  }

  Future<void> _copy_csv(String type) async {
    final csv = await AppScope.of(context).api.download_text(
      '/api/admin/reports/export',
      {'type': type, 'from': _from, 'to': _to},
    );
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) {
      show_toast(context, 'Report copied. Paste it into a spreadsheet');
    }
  }

  List<Widget> _counts(String title, Object? value) => [
    SectionHead(title),
    TableWrapper(
      label: title,
      columns: const ['Status', 'Count'],
      numeric_columns: const {1},
      rows: [
        for (final row in rows_of(value))
          [label_of(row['status'] as String?), '${row['total']}'],
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: 'Reports',
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DateField(
              label: 'From',
              value: _from,
              can_clear: false,
              on_change: (date) => _set_date(true, date),
            ),
          ),
          const SizedBox(width: Spacing.SM),
          Expanded(
            child: DateField(
              label: 'To',
              value: _to,
              can_clear: false,
              on_change: (date) => _set_date(false, date),
            ),
          ),
        ],
      ),
      AsyncView(
        key: ValueKey('$_from|$_to'),
        load: () =>
            AppScope.of(context).api
                .get('/api/admin/reports/summary', {'from': _from, 'to': _to}),
        builder: (context, data, _) {
          final times = data['queue_times'] as Map? ?? const {};
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatGrid([
                (
                  'Net Collected',
                  format_money(data['net_collected_centavos']),
                  null,
                ),
                ('Voided', format_money(data['voided_centavos']), null),
                (
                  'Average Wait',
                  times['average_wait_minutes'] == null
                      ? 'No Data'
                      : '${times['average_wait_minutes']} min',
                  null,
                ),
                (
                  'Average Service',
                  times['average_service_minutes'] == null
                      ? 'No Data'
                      : '${times['average_service_minutes']} min',
                  null,
                ),
              ]),
              const SectionHead('By Payment Method'),
              TableWrapper(
                label: 'By Payment Method',
                columns: const ['Method', 'Amount'],
                numeric_columns: const {1},
                rows: [
                  for (final row in rows_of(data['by_method']))
                    [
                      label_of(row['method'] as String?),
                      format_money(row['amount_centavos']),
                    ],
                ],
              ),
              const SectionHead('By Collector'),
              TableWrapper(
                label: 'By Collector',
                columns: const ['Collector', 'Entries', 'Amount'],
                numeric_columns: const {1, 2},
                rows: [
                  for (final row in rows_of(data['by_collector']))
                    [
                      '${row['collector_name']}',
                      '${row['entry_count']}',
                      format_money(row['amount_centavos']),
                    ],
                ],
              ),
              ..._counts('Orders', data['orders']),
              ..._counts('Queue Numbers', data['tickets']),
              ..._counts('Visits', data['visits']),
            ],
          );
        },
      ),
      const SectionHead('Export'),
      JustifyRow(
        justify: RowJustify.between,
        children: [
          for (final type in const ['transactions', 'payments', 'orders'])
            AppButton(
              'Copy ${label_of(type)} CSV',
              short_label: label_of(type),
              tone: ButtonTone.secondary,
              on_press: () => _copy_csv(type),
            ),
        ],
      ),
    ],
  );
}
