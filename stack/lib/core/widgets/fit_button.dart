import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'label_text.dart';

class FitButton extends StatelessWidget {
  const FitButton({
    super.key,
    required this.label,
    required this.icon,
    required this.on_pressed,
    this.outlined = false,
    this.busy = false,
  });

  static const double icon_only_below = 104;

  final String label;
  final IconData icon;
  final VoidCallback? on_pressed;
  final bool outlined;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.hasBoundedWidth &&
            constraints.maxWidth < icon_only_below;
        final action = busy ? null : on_pressed;
        final leading = busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon);
        if (compact) {
          final style = IconButton.styleFrom(
            minimumSize: Size(constraints.maxWidth, 52),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius_control),
            ),
          );
          return outlined
              ? IconButton.outlined(
                  tooltip: label,
                  onPressed: action,
                  style: style,
                  icon: leading,
                )
              : IconButton.filled(
                  tooltip: label,
                  onPressed: action,
                  style: style,
                  icon: leading,
                );
        }
        return outlined
            ? OutlinedButton.icon(
                onPressed: action,
                icon: leading,
                label: LabelText(label),
              )
            : FilledButton.icon(
                onPressed: action,
                icon: leading,
                label: LabelText(label),
              );
      },
    );
  }
}
