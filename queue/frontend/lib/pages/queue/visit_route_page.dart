import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_text_field.dart';
import '../../components/common/async_view.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../components/common/states.dart';
import '../../components/common/toast.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../state/app_scope.dart';

class VisitRoutePage extends StatefulWidget {
  const VisitRoutePage({super.key});

  @override
  State<VisitRoutePage> createState() => _VisitRoutePageState();
}

class _VisitRoutePageState extends State<VisitRoutePage> {
  String _date = iso_day(DateTime.now());

  Future<void> _pick_date() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_date),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = iso_day(picked));
  }

  Future<void> _move(
    List<Record> stops,
    int index,
    int step,
    Future<void> Function() reload,
  ) async {
    final ids = [for (final stop in stops) stop['id'] as int];
    final moved = ids.removeAt(index);
    ids.insert(index + step, moved);
    await AppScope.of(context).api
        .post('/api/visits/reorder', {'visit_date': _date, 'ids': ids});
    await reload();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PickerField(
        label: 'Visit Date',
        value: format_date(_date),
        icon: 'calendar',
        on_tap: _pick_date,
      ),
      AsyncView(
        key: ValueKey(_date),
        load: () =>
            AppScope.of(context).api
                .get('/api/visits', {'visit_date': _date, 'page_size': '100'}),
        builder: (context, data, reload) {
          final visits = rows_of(data['items']);
          final route = visits
              .where(
                (v) => const ['scheduled', 'on_the_way'].contains(v['status']),
              )
              .toList();
          final others = visits.where((v) => !route.contains(v)).toList();
          if (visits.isEmpty) {
            return EmptyState(
              title: 'No Visits',
              body: 'No visits are listed for this date',
              icon: 'map',
              action: AppButton('Refresh', icon: 'refresh', on_press: reload),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHead(
                'Route Order',
                trailing: AppIconButton(
                  'refresh',
                  label: 'Refresh',
                  on_press: reload,
                ),
              ),
              for (var i = 0; i < route.length; i++)
                ListRow(
                  title: '${i + 1}. ${route[i]['buyer_name']}',
                  subtitle: format_address(route[i]['address_snapshot'] as Map),
                  value: format_money(route[i]['expected_centavos']),
                  status: route[i]['status'] as String,
                  on_tap: () async {
                    await open_record(context, VISITS, route[i]['id'] as int);
                    await reload();
                  },
                  actions: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIconButton(
                          'arrow_up',
                          label: 'Move Up',
                          on_press: i == 0
                              ? null
                              : () => _move(
                                  route,
                                  i,
                                  -1,
                                  reload,
                                ).catchError(_report),
                        ),
                        AppIconButton(
                          'arrow_down',
                          label: 'Move Down',
                          on_press: i == route.length - 1
                              ? null
                              : () => _move(
                                  route,
                                  i,
                                  1,
                                  reload,
                                ).catchError(_report),
                        ),
                      ],
                    ),
                  ],
                ),
              if (others.isNotEmpty) const SectionHead('Other Visits'),
              for (final visit in others)
                record_row(context, VISITS, visit, reload),
            ],
          );
        },
      ),
    ],
  );

  void _report(Object error) {
    if (mounted) show_error_toast(context, error);
  }
}
