import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_icon.dart';

class SelectMenu<T> extends StatelessWidget {
  const SelectMenu({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.on_change,
  });
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> on_change;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: format_text(label),
    initialValue: value,
    position: PopupMenuPosition.under,
    constraints: const BoxConstraints(maxHeight: Sizes.WHEEL_HEIGHT),
    onSelected: on_change,
    itemBuilder: (_) => [
      for (final entry in options.entries)
        PopupMenuItem<T>(value: entry.key, child: Text(entry.value)),
    ],
    child: Container(
      constraints: const BoxConstraints(minHeight: Sizes.TOUCH_TARGET),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.SM),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.of(context).border),
        borderRadius: BorderRadius.circular(Radii.MEDIUM),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(options[value] ?? '', overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: Spacing.XS),
          const AppIcon('chevron_down'),
        ],
      ),
    ),
  );
}
