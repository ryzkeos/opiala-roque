import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_icon.dart';
import 'toast.dart';
import 'responsive_label.dart';

enum ButtonTone { primary, secondary, danger, text }

class AppButton extends StatefulWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.on_press,
    this.tone = ButtonTone.primary,
    this.icon,
    this.short_label,
  });
  final String label;
  final Future<void> Function()? on_press;
  final ButtonTone tone;
  final String? icon;
  final String? short_label;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _is_busy = false;

  Future<void> _run() async {
    setState(() => _is_busy = true);
    try {
      await widget.on_press!();
    } catch (error) {
      if (mounted) show_error_toast(context, error);
    } finally {
      if (mounted) setState(() => _is_busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (Color fill, Color ink, Color line) = switch (widget.tone) {
      ButtonTone.primary => (colors.accent, colors.on_accent, colors.accent),
      ButtonTone.secondary => (Colors.transparent, colors.text, colors.border),
      ButtonTone.danger => (Colors.transparent, colors.error, colors.error),
      ButtonTone.text => (
        Colors.transparent,
        colors.accent,
        Colors.transparent,
      ),
    };
    final is_enabled = widget.on_press != null && !_is_busy;
    final is_compact = is_compact_width(context);
    final has_icon =
        widget.icon != null && !(is_compact && widget.short_label != null);
    return Opacity(
      opacity: widget.on_press == null ? 0.5 : 1,
      child: TextButton(
        onPressed: is_enabled ? _run : null,
        style: TextButton.styleFrom(
          backgroundColor: fill,
          disabledBackgroundColor: fill,
          foregroundColor: ink,
          disabledForegroundColor: ink,
          minimumSize: const Size(Sizes.TOUCH_TARGET, Sizes.CONTROL_HEIGHT),
          padding: EdgeInsets.symmetric(
            horizontal: is_compact ? Spacing.SM : Spacing.LG,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.MEDIUM),
            side: BorderSide(color: line),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_is_busy)
              SizedBox.square(
                dimension: Sizes.ICON,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: ink,
                  semanticsLabel: 'Loading',
                ),
              )
            else if (has_icon)
              AppIcon(widget.icon!, color: ink),
            if (_is_busy || has_icon) const SizedBox(width: Spacing.SM),
            Flexible(
              child: ResponsiveLabel(widget.label, short: widget.short_label),
            ),
          ],
        ),
      ),
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.on_press,
    this.badge = 0,
  });
  final String icon;
  final String label;
  final VoidCallback? on_press;
  final int badge;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: format_text(label),
    onPressed: on_press,
    constraints: const BoxConstraints(
      minWidth: Sizes.TOUCH_TARGET,
      minHeight: Sizes.TOUCH_TARGET,
    ),
    icon: Badge(
      isLabelVisible: badge > 0,
      label: Text(badge > 99 ? '99+' : '$badge'),
      child: AppIcon(icon),
    ),
  );
}
