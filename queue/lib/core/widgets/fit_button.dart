import 'package:flutter/material.dart';

import 'fit_row.dart';
import 'label_text.dart';

class FitButton extends StatelessWidget {
  const FitButton({
    super.key,
    required this.icon,
    required this.label,
    required this.on_pressed,
    this.outlined = false,
    this.destructive = false,
    this.busy = false,
  });

  static const double label_min_width = 104;
  static const double height = 52;

  final IconData icon;
  final String label;
  final VoidCallback? on_pressed;
  final bool outlined;
  final bool destructive;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cell = FitScope.maybe_of(context);
    final compact = cell != null && cell < label_min_width;
    final action = busy ? null : on_pressed;
    final size = WidgetStatePropertyAll(const Size(0, height));
    final glyph = busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon);

    if (compact) {
      final style = outlined
          ? IconButton.styleFrom(
              minimumSize: const Size(0, height),
              foregroundColor: destructive ? scheme.error : null,
            )
          : IconButton.styleFrom(
              minimumSize: const Size(0, height),
              backgroundColor: destructive ? scheme.error : null,
              foregroundColor: destructive ? scheme.onError : null,
            );
      return outlined
          ? IconButton.outlined(
              tooltip: label,
              onPressed: action,
              icon: glyph,
              style: style,
            )
          : IconButton.filled(
              tooltip: label,
              onPressed: action,
              icon: glyph,
              style: style,
            );
    }

    if (outlined) {
      return OutlinedButton.icon(
        onPressed: action,
        icon: glyph,
        label: LabelText(label),
        style: ButtonStyle(
          minimumSize: size,
          foregroundColor: destructive
              ? WidgetStatePropertyAll(scheme.error)
              : null,
        ),
      );
    }
    return FilledButton.icon(
      onPressed: action,
      icon: glyph,
      label: LabelText(label),
      style: ButtonStyle(
        minimumSize: size,
        backgroundColor: destructive
            ? WidgetStatePropertyAll(scheme.error)
            : null,
        foregroundColor: destructive
            ? WidgetStatePropertyAll(scheme.onError)
            : null,
      ),
    );
  }
}
