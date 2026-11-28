import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../components/common/app_button.dart';
import '../components/common/async_view.dart';
import '../components/common/layout.dart';
import '../components/common/paged_list.dart';
import '../state/app_scope.dart';
import 'record_actions.dart';
import 'record_config.dart';
import 'record_extras.dart';
import '../components/common/justify_row.dart';

Future<void> open_record(BuildContext context, RecordConfig config, int id) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordDetailPage(config: config, id: id),
      ),
    );

Widget record_row(
  BuildContext context,
  RecordConfig config,
  Record record,
  Future<void> Function() reload,
) {
  final text = config.row(record);
  return ListRow(
    title: text.title,
    subtitle: text.subtitle,
    value: text.value,
    status: record['status'] as String?,
    on_tap: () async {
      await open_record(context, config, record['id'] as int);
      await reload();
    },
  );
}

class RecordList extends StatelessWidget {
  const RecordList(
    this.config, {
    super.key,
    this.query = const {},
    this.has_status_filter = true,
    this.signal,
  });
  final RecordConfig config;
  final Map<String, String> query;
  final bool has_status_filter;
  final ReloadSignal? signal;

  @override
  Widget build(BuildContext context) => PagedList(
    path: config.path,
    query: query,
    signal: signal,
    statuses: has_status_filter ? config.statuses : const [],
    empty_title: 'No ${config.plural}',
    item_builder: (row_context, record, reload) =>
        record_row(row_context, config, record, reload),
  );
}

class RecordListPage extends StatelessWidget {
  const RecordListPage(this.config, {super.key});
  final RecordConfig config;

  @override
  Widget build(BuildContext context) =>
      DetailScaffold(title: config.plural, children: [RecordList(config)]);
}

class RecordDetailPage extends StatelessWidget {
  const RecordDetailPage({super.key, required this.config, required this.id});
  final RecordConfig config;
  final int id;

  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: config.title,
    children: [
      AsyncView(
        load: () => AppScope.of(context).api.get('${config.path}/$id'),
        builder: (context, record, reload) {
          final actions = visible_actions(context, config, record);
          final history = rows_of(record['history']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: StatusTag(record['status'] as String),
              ),
              DetailList(config.details(record)),
              JustifyRow(
                justify: RowJustify.between,
                children: [
                  for (final transition in actions)
                    AppButton(
                      action_label(config, transition.action),
                      short_label: action_short_label(
                        config,
                        transition.action,
                      ),
                      tone: action_tone(transition.action),
                      on_press: () => run_record_action(
                        context,
                        config,
                        record,
                        transition,
                        reload,
                      ),
                    ),
                ],
              ),
              ...record_extras(context, config, record, reload),
              if (history.isNotEmpty) const SectionHead('History'),
              for (final entry in history)
                ListRow(
                  title: label_of(entry['action'] as String?),
                  subtitle:
                      '${entry['actor_name'] ?? 'System'} | ${format_date_time(entry['created_at'])}',
                  status: entry['to_status'] as String?,
                ),
            ],
          );
        },
      ),
    ],
  );
}
