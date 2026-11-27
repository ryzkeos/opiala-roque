import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'marquee_text.dart';

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.highlight = false,
    this.on_tap,
  });

  final String value;
  final String label;
  final bool highlight;
  final VoidCallback? on_tap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = highlight ? scheme.primary : scheme.surface;
    final value_color = highlight ? scheme.onPrimary : scheme.onSurface;
    final label_color =
        highlight ? scheme.onPrimary.withAlpha(210) : scheme.onSurfaceVariant;
    return Material(
      color: background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius_card),
        side: BorderSide(color: highlight ? scheme.primary : scheme.outline),
      ),
      child: InkWell(
        onTap: on_tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: value_color,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              MarqueeText(
                label,
                text_align: TextAlign.center,
                style: TextStyle(fontSize: 12, color: label_color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
