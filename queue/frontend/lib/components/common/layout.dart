import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';
import 'states.dart';

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.on_refresh});
  final List<Widget> children;
  final Future<void> Function()? on_refresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Spacing.LG),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Sizes.CONTENT_WIDTH),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
    return on_refresh == null
        ? list
        : RefreshIndicator(onRefresh: on_refresh!, child: list);
  }
}

class DetailScaffold extends StatelessWidget {
  const DetailScaffold({
    super.key,
    required this.title,
    required this.children,
  });
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: PageBody(
        children: [
          PageHead(
            title: title,
            trailing: AppButton(
              'Back',
              icon: 'back',
              tone: ButtonTone.text,
              on_press: () async => Navigator.of(context).pop(),
            ),
          ),
          ...children,
        ],
      ),
    ),
  );
}

class PageHead extends StatelessWidget {
  const PageHead({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Spacing.LG),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  format_text(title),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (subtitle != null)
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Spacing.XL, bottom: Spacing.SM),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              format_text(title),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (Color color, String icon) = switch (status) {
      'approved' ||
      'active' ||
      'paid' ||
      'done' ||
      'released' ||
      'collected' ||
      'available' => (colors.success, 'check'),
      'pending' ||
      'waiting' ||
      'skipped' ||
      'not_home' ||
      'draft' => (colors.warning, 'ticket'),
      'rejected' ||
      'cancelled' ||
      'voided' ||
      'suspended' ||
      'no_show' ||
      'expired' => (colors.error, 'close'),
      _ => (colors.info, 'bell'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.SM,
        vertical: Spacing.XS,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(Radii.SMALL),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: TypeScale.CAPTION, color: color),
          const SizedBox(width: Spacing.XS),
          Text(
            label_of(status),
            style: TextStyle(fontSize: TypeScale.CAPTION, color: color),
          ),
        ],
      ),
    );
  }
}

class MarqueeText extends StatefulWidget {
  const MarqueeText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  final _scroll = ScrollController();
  bool _is_running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _slide());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _slide() async {
    if (_is_running) return;
    _is_running = true;
    while (mounted && _scroll.hasClients) {
      final distance = _scroll.position.maxScrollExtent;
      if (distance <= 0 || MediaQuery.of(context).disableAnimations) break;
      final duration = Duration(milliseconds: (distance * 30).round() + 500);
      for (final target in [distance, 0.0]) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted || !_scroll.hasClients) return;
        await _scroll.animateTo(
          target,
          duration: duration,
          curve: Curves.linear,
        );
      }
    }
    _is_running = false;
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(widget.text, maxLines: 1, style: widget.style);
    if (MediaQuery.of(context).disableAnimations) {
      return Text(
        widget.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: widget.style,
      );
    }
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: text,
      ),
    );
  }
}

class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.status,
    this.value,
    this.leading,
    this.on_tap,
    this.actions = const [],
  });
  final String title;
  final String? subtitle;
  final String? status;
  final String? value;
  final Widget? leading;
  final VoidCallback? on_tap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: on_tap,
    child: Container(
      constraints: const BoxConstraints(minHeight: Sizes.CONTROL_HEIGHT * 1.4),
      padding: const EdgeInsets.symmetric(vertical: Spacing.SM),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.of(context).border.withAlpha(90)),
        ),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: Spacing.MD)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  title,
                  key: ValueKey(title),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.SM),
          if (value != null || status != null)
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (value != null)
                  Text(
                    value!,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                if (status != null) StatusTag(status!),
              ],
            ),
          ...actions,
        ],
      ),
    ),
  );
}

class DetailList extends StatelessWidget {
  const DetailList(this.entries, {super.key});
  final List<(String, Object?)> entries;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (label, value) in entries)
        if (value != null && '$value'.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: Spacing.SM),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.of(context).border.withAlpha(90),
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    format_text(label),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: Spacing.MD),
                Expanded(
                  flex: 3,
                  child: SelectableText('$value', textAlign: TextAlign.right),
                ),
              ],
            ),
          ),
    ],
  );
}

class StatGrid extends StatelessWidget {
  const StatGrid(this.stats, {super.key});
  final List<(String, String, VoidCallback?)> stats;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      final columns = limits.maxWidth < Sizes.PHONE_BREAKPOINT ? 2 : 3;
      final rows = <Widget>[];
      for (var start = 0; start < stats.length; start += columns) {
        final slice = stats.skip(start).take(columns).toList();
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.SM),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < slice.length; i++) ...[
                    if (i > 0) const SizedBox(width: Spacing.SM),
                    Expanded(child: _tile(context, slice[i])),
                  ],
                ],
              ),
            ),
          ),
        );
      }
      return Column(children: rows);
    },
  );

  Widget _tile(BuildContext context, (String, String, VoidCallback?) stat) {
    final (label, value, on_tap) = stat;
    return InkWell(
      onTap: on_tap,
      borderRadius: BorderRadius.circular(Radii.LARGE),
      child: Container(
        padding: const EdgeInsets.all(Spacing.MD),
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          border: Border.all(color: AppColors.of(context).border),
          borderRadius: BorderRadius.circular(Radii.LARGE),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: Theme.of(context).textTheme.titleLarge),
            ),
            Text(
              format_text(label),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class SegmentBar extends StatelessWidget {
  const SegmentBar({
    super.key,
    required this.options,
    required this.selected,
    required this.on_select,
  });
  final Map<String, String> options;
  final String selected;
  final ValueChanged<String> on_select;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: limits.maxWidth),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final entry in options.entries)
              Padding(
                padding: const EdgeInsets.only(right: Spacing.XS),
                child: ChoiceChip(
                  label: Text(entry.value),
                  selected: entry.key == selected,
                  onSelected: (_) => on_select(entry.key),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class TableWrapper extends StatelessWidget {
  const TableWrapper({
    super.key,
    required this.label,
    required this.columns,
    required this.rows,
    this.numeric_columns = const {},
  });
  final String label;
  final List<String> columns;
  final List<List<String>> rows;
  final Set<int> numeric_columns;

  @override
  Widget build(BuildContext context) => rows.isEmpty
      ? const EmptyState(title: 'No Data', body: 'Nothing to show yet')
      : _table();

  Widget _table() => Semantics(
    label: format_text(label),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 360),
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [
              for (var i = 0; i < columns.length; i++)
                DataColumn(
                  label: Text(format_text(columns[i])),
                  numeric: numeric_columns.contains(i),
                ),
            ],
            rows: [
              for (final row in rows)
                DataRow(
                  cells: [
                    for (final cell in row)
                      DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Tooltip(
                            message: cell,
                            child: Text(
                              cell,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
