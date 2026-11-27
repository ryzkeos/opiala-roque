import 'dart:async';

import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../services/api_client.dart';
import '../../theme/tokens.dart';
import 'app_icon.dart';

OverlayEntry? _current;
Timer? _timer;

void _dismiss() {
  _timer?.cancel();
  _current?.remove();
  _current = null;
}

void show_toast(BuildContext context, String message, {bool is_error = false}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _dismiss();
  final colors = AppColors.of(context);
  final tone = is_error ? colors.error : colors.success;
  _current = OverlayEntry(
    builder: (context) => Positioned(
      left: Spacing.LG,
      right: Spacing.LG,
      bottom:
          MediaQuery.of(context).viewInsets.bottom +
          MediaQuery.of(context).padding.bottom +
          Sizes.CONTROL_HEIGHT * 2,
      child: Center(
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: colors.surface,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.MEDIUM),
              side: BorderSide(color: tone),
            ),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.MD),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(is_error ? 'alert' : 'check', color: tone),
                  const SizedBox(width: Spacing.SM),
                  Flexible(child: Text(format_text(message))),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(_current!);
  _timer = Timer(const Duration(seconds: 4), _dismiss);
}

String error_message(Object error) =>
    error is ApiException ? error.message : 'Something went wrong. Try again';

void show_error_toast(BuildContext context, Object error) =>
    show_toast(context, error_message(error), is_error: true);
