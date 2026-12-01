import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'label_text.dart';

class FitAction {
  const FitAction({
    required this.label,
    required this.icon,
    required this.on_pressed,
    this.outlined = false,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? on_pressed;
  final bool outlined;
  final bool busy;
}

class FitRow extends StatelessWidget {
  const FitRow({super.key, required this.actions, this.gap = 10});

  final List<FitAction> actions;
  final double gap;

  static const double icon_only_below = 104;
  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = actions.length;
        final cell = (constraints.maxWidth - gap * (count - 1)) / count;
        final children = <Widget>[];
        for (var i = 0; i < count; i++) {
          if (i > 0) children.add(SizedBox(width: gap));
          children.add(SizedBox(width: cell, child: _button(actions[i], cell)));
        }
        return Row(children: children);
      },
    );
  }

  Widget _button(FitAction action, double cell) {
    final icon = action.busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(action.icon);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radius_control),
    );
    if (cell < icon_only_below) {
      final style = IconButton.styleFrom(
        minimumSize: Size(cell, height),
        maximumSize: Size(cell, height),
        shape: shape,
      );
      return action.outlined
          ? IconButton.outlined(
              tooltip: action.label,
              onPressed: action.on_pressed,
              icon: icon,
              style: style,
            )
          : IconButton.filled(
              tooltip: action.label,
              onPressed: action.on_pressed,
              icon: icon,
              style: style,
            );
    }
    final label = LabelText(action.label);
    return action.outlined
        ? OutlinedButton.icon(
            onPressed: action.on_pressed,
            icon: icon,
            label: label,
          )
        : FilledButton.icon(
            onPressed: action.on_pressed,
            icon: icon,
            label: label,
          );
  }
}
