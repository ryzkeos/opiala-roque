import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/line_labels.dart';
import '../../core/structures/line_view.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/line_dots.dart';
import '../../core/widgets/status_chip.dart';

class LinePanel extends StatefulWidget {
  const LinePanel({super.key, required this.line});

  final LineInfo line;

  @override
  State<LinePanel> createState() => _LinePanelState();
}

class _LinePanelState extends State<LinePanel> {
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
    final line = widget.line;
    final view = LineView.from_info(line);
    final entry = line.my_entry;
    final turn_until = entry?.turn_until;
    final tone = line.has_turn
        ? ChipTone.success
        : line.has_availed
        ? ChipTone.info
        : line.is_waiting
        ? ChipTone.warning
        : ChipTone.neutral;
    final headline = entry == null
        ? line_count_label(line.length)
        : status_label(entry.status);
    return AppCard(
      color: line.has_turn ? AppColors.primary_soft.withAlpha(60) : null,
      border_color: line.has_turn ? scheme.primary : null,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: LabelText(
                  headline,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (entry != null)
                StatusChip(label: status_label(entry.status), tone: tone),
            ],
          ),
          const SizedBox(height: 12),
          LineDots(view: view),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _stat(context, '${line.length}', 'In Line')),
              Expanded(
                child: _stat(
                  context,
                  view.has_me ? '${view.people_ahead}' : '-',
                  'Ahead',
                ),
              ),
              Expanded(
                child: _stat(
                  context,
                  view.has_me ? '${view.people_behind}' : '-',
                  'Behind',
                ),
              ),
            ],
          ),
          if (line.has_turn && turn_until != null) ...[
            const SizedBox(height: 10),
            LabelText(
              time_left(turn_until),
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        LabelText(
          value,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        LabelText(label, style: TextStyle(color: scheme.onSurfaceVariant)),
      ],
    );
  }
}
