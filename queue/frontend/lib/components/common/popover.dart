import 'dart:math';

import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';

Future<T?> show_popover<T>(
  BuildContext trigger_context, {
  required String label,
  required WidgetBuilder builder,
}) {
  final media = MediaQuery.of(trigger_context);
  Widget panel(BuildContext context) => Semantics(
    scopesRoute: true,
    namesRoute: true,
    label: format_text(label),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.MD),
      child: builder(context),
    ),
  );
  if (media.size.width < Sizes.PHONE_BREAKPOINT) {
    return showModalBottomSheet<T>(
      context: trigger_context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => SafeArea(child: panel(context)),
    );
  }
  final overlay =
      Navigator.of(
            trigger_context,
            rootNavigator: true,
          ).overlay!.context.findRenderObject()!
          as RenderBox;
  final box = trigger_context.findRenderObject()! as RenderBox;
  final trigger = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  return showGeneralDialog<T>(
    context: trigger_context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: media.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 120),
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, __) => CustomSingleChildLayout(
      delegate: _PopoverLayout(trigger),
      child: Material(
        color: AppColors.of(context).surface,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.LARGE),
          side: BorderSide(color: AppColors.of(context).border),
        ),
        child: panel(context),
      ),
    ),
  );
}

class _PopoverLayout extends SingleChildLayoutDelegate {
  _PopoverLayout(this.trigger);
  final Rect trigger;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final below = constraints.maxHeight - trigger.bottom - Spacing.LG;
    final above = trigger.top - Spacing.LG;
    final width = min(Sizes.POPOVER_WIDTH, constraints.maxWidth - Spacing.LG);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: max(0, max(below, above)),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child_size) {
    final fits_below =
        trigger.bottom + Spacing.SM + child_size.height <= size.height;
    final space_above = trigger.top - Spacing.SM - child_size.height;
    final top = fits_below || space_above < 0
        ? min(trigger.bottom + Spacing.SM, size.height - child_size.height)
        : space_above;
    final left = min(trigger.left, size.width - child_size.width - Spacing.SM);
    return Offset(max(Spacing.SM, left), max(0, top));
  }

  @override
  bool shouldRelayout(_PopoverLayout old) => old.trigger != trigger;
}
