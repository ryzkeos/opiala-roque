import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/state/app_state.dart';
import '../../core/structures/line_view.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import '../item/item_screen.dart';

class LinesScreen extends StatelessWidget {
  const LinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My Lines')),
      body: AsyncView<List<MyLine>>(
        reload_key: state.refresh_tick,
        load: (_) => state.run((token) => state.client.my_lines(token)),
        builder: (context, lines, refresh) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: lines.isEmpty
                ? ListView(
                    children: const [
                      EmptyState(
                        icon: Icons.groups_2_outlined,
                        title: 'No Lines Yet',
                        message: 'Join a line from the market.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.page_padding,
                      4,
                      AppTheme.page_padding,
                      24,
                    ),
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _LineCard(line: lines[index]),
                  ),
          );
        },
      ),
    );
  }
}

class _LineCard extends StatefulWidget {
  const _LineCard({required this.line});

  final MyLine line;

  @override
  State<_LineCard> createState() => _LineCardState();
}

class _LineCardState extends State<_LineCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.read(context);
    final line = widget.line;
    final item = line.item;
    final status = line.entry.status;
    final view = LineView.from_position(
      length: item.line_length,
      position: line.position,
    );
    final has_turn = status == EntryStatus.turn;
    final turn_until = line.entry.turn_until;
    return AppCard(
      border_color: has_turn ? scheme.primary : null,
      border_width: has_turn ? 2 : 1,
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ItemScreen(item_id: item.id)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: MarqueeText(
                  '${title_case(item.denomination)} ${item.year}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: status_label(status),
                tone: has_turn
                    ? ChipTone.success
                    : status == EntryStatus.availed
                    ? ChipTone.info
                    : ChipTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: LabelText(
              item.owner_name,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: LabelText(
                  status == EntryStatus.availed
                      ? 'Finish in Peso Collector'
                      : has_turn && turn_until != null
                      ? time_left(turn_until)
                      : ahead_label(view.people_ahead),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: has_turn ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
              LabelText(
                format_price(item.price),
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          if (has_turn || status == EntryStatus.availed) ...[
            const SizedBox(height: 12),
            FitRow(
              children: [
                FitButton(
                  label: 'Open App',
                  icon: Icons.open_in_new_rounded,
                  on_pressed: () => state.client.open_array(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
