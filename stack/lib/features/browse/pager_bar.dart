import 'package:flutter/material.dart';

import '../../core/format/stack_format.dart';
import '../../core/structures/pager.dart';
import '../../core/widgets/label_text.dart';

class PagerBar extends StatelessWidget {
  const PagerBar({
    super.key,
    required this.pager,
    required this.noun_one,
    required this.noun_many,
    required this.on_page,
  });

  final Pager pager;
  final String noun_one;
  final String noun_many;
  final ValueChanged<int> on_page;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final numbers = pager.window();
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: LabelText(
                  'Page ${pager.page} of ${pager.page_count}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              LabelText(
                count_label(pager.total, noun_one, noun_many),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _cell(
                context,
                child: const Icon(Icons.chevron_left_rounded),
                label: 'Previous Page',
                enabled: pager.has_previous,
                on_tap: () => on_page(pager.page - 1),
              ),
              for (final number in numbers)
                _cell(
                  context,
                  child: Text(number == null ? '...' : '$number'),
                  label: number == null ? 'More pages' : 'Page $number',
                  selected: number == pager.page,
                  enabled: number != null,
                  on_tap: () => on_page(number!),
                ),
              _cell(
                context,
                child: const Icon(Icons.chevron_right_rounded),
                label: 'Next Page',
                enabled: pager.has_next,
                on_tap: () => on_page(pager.page + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context, {
    required Widget child,
    required String label,
    required bool enabled,
    required VoidCallback on_tap,
    bool selected = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected
        ? scheme.onPrimary
        : enabled
        ? scheme.onSurface
        : scheme.onSurfaceVariant.withAlpha(120);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: Material(
            color: selected ? scheme.primary : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: selected ? scheme.primary : scheme.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled && !selected ? on_tap : null,
              child: SizedBox(
                height: 44,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DefaultTextStyle(
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: foreground,
                      ),
                      child: IconTheme(
                        data: IconThemeData(color: foreground),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
