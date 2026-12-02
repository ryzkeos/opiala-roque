import 'package:flutter/material.dart';

import '../../core/format/format_utils.dart';
import '../../core/navigation/stack_frame.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';

class StackScreen extends StatelessWidget {
  const StackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final nav = state.nav;
    return ListenableBuilder(
      listenable: nav,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final frames = nav.frames;
        final recent = nav.recent;
        return Scaffold(
          appBar: AppBar(title: const Text('Stack')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              28,
            ),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      'Last In, First Out',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Every page you open is pushed on top. Back pops the top page, so the page opened last closes first.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: StatTile(value: '${nav.depth}', label: 'Size'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatTile(
                            value: _kind_name(nav.top),
                            label: 'Peek',
                            highlight: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatTile(
                            value: '${recent.length}',
                            label: 'Viewed',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FitRow(
                children: [
                  FitButton(
                    label: 'Pop',
                    icon: Icons.vertical_align_top_rounded,
                    outlined: true,
                    on_pressed: nav.can_go_back
                        ? () {
                            nav.back();
                            state.go_to_tab(1);
                          }
                        : null,
                  ),
                  FitButton(
                    label: 'Clear',
                    icon: Icons.layers_clear_outlined,
                    on_pressed: nav.can_go_back ? nav.reset : null,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionHeader(title: 'Open Pages'),
              const SizedBox(height: 10),
              for (var i = 0; i < frames.length; i++) ...[
                _FrameRow(
                  frame: frames[i],
                  depth: frames.length - i,
                  is_top: i == 0,
                  on_tap: () {
                    nav.pop_to(frames[i]);
                    state.go_to_tab(1);
                  },
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 14),
              SectionHeader(
                title: 'Recently Viewed',
                action_label: recent.isEmpty ? null : 'Clear',
                on_action: nav.clear_recent,
              ),
              const SizedBox(height: 10),
              if (recent.isEmpty)
                const EmptyState(
                  icon: Icons.history_rounded,
                  title: 'Nothing Viewed Yet',
                  message: 'Items you open appear here, newest on top.',
                )
              else
                for (final entry in recent) ...[
                  _RecentRow(
                    entry: entry,
                    on_tap: () {
                      nav.open(ItemFrame(item_id: entry.item_id, label: entry.label));
                      state.go_to_tab(1);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        );
      },
    );
  }

  String _kind_name(StackFrame frame) => title_case(frame.kind);
}

class _FrameRow extends StatelessWidget {
  const _FrameRow({
    required this.frame,
    required this.depth,
    required this.is_top,
    required this.on_tap,
  });

  final StackFrame frame;
  final int depth;
  final bool is_top;
  final VoidCallback on_tap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      on_tap: on_tap,
      color: is_top ? scheme.primaryContainer : null,
      border_color: is_top ? scheme.primary : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: LabelText(
              '$depth',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Icon(frame.icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: MarqueeText(
              frame.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
          if (is_top) const StatusChip(label: 'Top', tone: ChipTone.success),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.entry, required this.on_tap});

  final RecentItem entry;
  final VoidCallback on_tap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      on_tap: on_tap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.payments_outlined, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  entry.label,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                LabelText(
                  entry.owner_name.isEmpty ? '-' : entry.owner_name,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
