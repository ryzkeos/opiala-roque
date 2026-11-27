import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum ChipTone { neutral, success, warning, danger, info, accent }

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone = ChipTone.neutral});

  final String label;
  final ChipTone tone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = _base_color(context);
    final foreground = dark ? Color.lerp(base, Colors.white, 0.35)! : base;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: base.withAlpha(dark ? 50 : 32),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: base.withAlpha(110)),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }

  Color _base_color(BuildContext context) {
    switch (tone) {
      case ChipTone.success:
        return AppColors.success;
      case ChipTone.warning:
        return AppColors.warning;
      case ChipTone.danger:
        return AppColors.danger;
      case ChipTone.info:
        return AppColors.info;
      case ChipTone.accent:
        return AppColors.warning;
      case ChipTone.neutral:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }
}
