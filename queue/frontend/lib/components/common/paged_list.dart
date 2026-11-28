import 'dart:async';

import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../services/api_client.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';
import 'async_view.dart';
import 'layout.dart';
import 'states.dart';
import 'justify_row.dart';

List<Map<String, Object?>> rows_of(Object? value) => [
  for (final row in (value as List? ?? const []))
    (row as Map).cast<String, Object?>(),
];

class PagedList extends StatefulWidget {
  const PagedList({
    super.key,
    required this.path,
    required this.item_builder,
    this.query = const {},
    this.statuses = const [],
    this.is_searchable = true,
    this.empty_title = 'Nothing Here Yet',
    this.empty_body = 'New records will show up here',
    this.signal,
  });
  final String path;
  final Widget Function(
    BuildContext context,
    Map<String, Object?> row,
    Future<void> Function() reload,
  )
  item_builder;
  final Map<String, String> query;
  final List<String> statuses;
  final bool is_searchable;
  final String empty_title;
  final String empty_body;
  final ReloadSignal? signal;

  @override
  State<PagedList> createState() => _PagedListState();
}

class _PagedListState extends State<PagedList> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _term = '';
  String _status = '';
  int _page = 1;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _on_search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _term = value.trim();
        _page = 1;
      });
    });
  }

  Future<ApiResult> _load() => AppScope.of(context).api.get(widget.path, {
    ...widget.query,
    if (_status.isNotEmpty) 'status': _status,
    if (_term.isNotEmpty) 'search': _term,
    'page': '$_page',
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.is_searchable)
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.SM),
          child: TextField(
            controller: _search,
            onChanged: _on_search,
            decoration: const InputDecoration(
              labelText: 'Search',
              suffixIcon: Padding(
                padding: EdgeInsets.all(Spacing.MD),
                child: AppIcon('search'),
              ),
            ),
          ),
        ),
      if (widget.statuses.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.SM),
          child: SegmentBar(
            justify: MainAxisAlignment.center,
            options: {
              '': 'All',
              for (final status in widget.statuses) status: label_of(status),
            },
            selected: _status,
            on_select: (value) => setState(() {
              _status = value;
              _page = 1;
            }),
          ),
        ),
      AsyncView(
        key: ValueKey('${widget.path}|${widget.query}|$_term|$_status|$_page'),
        signal: widget.signal,
        load: _load,
        builder: (context, data, reload) {
          final rows = rows_of(data['items']);
          final total = data['total'] as int? ?? 0;
          final size = data['page_size'] as int? ?? 20;
          final pages = total == 0 ? 1 : (total / size).ceil();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rows.isEmpty)
                EmptyState(title: widget.empty_title, body: widget.empty_body),
              for (final row in rows)
                KeyedSubtree(
                  key: ValueKey(row['id']),
                  child: widget.item_builder(context, row, reload),
                ),
              if (pages > 1 || _page > 1) ...[
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.SM),
                  child: Text(
                    'Page $_page of $pages',
                    textAlign: TextAlign.center,
                  ),
                ),
                JustifyRow(
                  justify: RowJustify.between,
                  children: [
                    AppButton(
                      'Previous',
                      tone: ButtonTone.secondary,
                      on_press: _page > 1
                          ? () async => setState(() => _page--)
                          : null,
                    ),
                    AppButton(
                      'Next',
                      tone: ButtonTone.secondary,
                      on_press: _page < pages
                          ? () async => setState(() => _page++)
                          : null,
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    ],
  );
}

Future<Map<String, Object?>?> show_record_picker(
  BuildContext context, {
  required String title,
  required String path,
  required (String, String) Function(Map<String, Object?> row) describe,
  Map<String, String> query = const {},
}) => Navigator.of(context).push<Map<String, Object?>>(
  MaterialPageRoute(
    builder: (_) => DetailScaffold(
      title: title,
      children: [
        PagedList(
          path: path,
          query: query,
          empty_body: 'No matching record was found',
          item_builder: (row_context, row, _) {
            final (heading, detail) = describe(row);
            return ListRow(
              title: heading,
              subtitle: detail,
              on_tap: () => Navigator.of(row_context).pop(row),
            );
          },
        ),
      ],
    ),
  ),
);
