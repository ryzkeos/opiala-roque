import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_icon.dart';
import 'toast.dart';

enum ButtonTone { primary, secondary, danger, text }

class AppButton extends StatefulWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.on_press,
    this.tone = ButtonTone.primary,
    this.icon,
  });
  final String label;
  final Future<void> Function()? on_press;
  final ButtonTone tone;
  final String? icon;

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
          padding: const EdgeInsets.symmetric(horizontal: Spacing.LG),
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
            else if (widget.icon != null)
              AppIcon(widget.icon!, color: ink),
            if (_is_busy || widget.icon != null)
              const SizedBox(width: Spacing.SM),
            Flexible(
              child: Text(
                format_text(widget.label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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

class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth < Sizes.PHONE_BREAKPOINT ? 2 : 4;
        final rows = <Widget>[];
        for (var start = 0; start < children.length; start += columns) {
          final slice = children.skip(start).take(columns).toList();
          rows.add(
            Padding(
              padding: const EdgeInsets.only(top: Spacing.SM),
              child: Row(
                children: [
                  for (var i = 0; i < slice.length; i++) ...[
                    if (i > 0) const SizedBox(width: Spacing.SM),
                    Expanded(child: slice[i]),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}
