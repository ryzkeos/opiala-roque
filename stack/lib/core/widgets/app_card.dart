import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.on_tap,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.border_color,
    this.border_width = 1,
  });

  final Widget child;
  final VoidCallback? on_tap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? border_color;
  final double border_width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppTheme.radius_card);
    return Material(
      color: color ?? scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: border_color ?? scheme.outline,
          width: border_width,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: on_tap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
