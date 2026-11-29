import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.rows = 5});
  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Column(
      children: [
        for (var i = 0; i < rows; i++)
          Container(
            height: Sizes.CONTROL_HEIGHT,
            margin: const EdgeInsets.only(bottom: Spacing.SM),
            decoration: BoxDecoration(
              color: AppColors.of(context).border.withAlpha(50),
              borderRadius: BorderRadius.circular(Radii.MEDIUM),
            ),
          ),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.icon = 'inbox',
    this.action,
  });
  final String title;
  final String body;
  final String icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.XL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(Spacing.LG),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
              child: AppIcon(icon, size: Sizes.ICON_LARGE, color: colors.muted),
            ),
            const SizedBox(height: Spacing.MD),
            Text(
              format_text(title),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Spacing.XS),
            Text(
              format_text(body),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (action != null) ...[
              const SizedBox(height: Spacing.LG),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.on_retry});
  final String message;
  final Future<void> Function() on_retry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: 'alert',
    title: 'Could Not Load',
    body: message,
    action: AppButton('Retry', icon: 'refresh', on_press: on_retry),
  );
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner(this.message, {super.key, this.icon = 'alert'});
  final String message;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: Spacing.MD),
      padding: const EdgeInsets.all(Spacing.MD),
      decoration: BoxDecoration(
        border: Border.all(color: colors.warning),
        borderRadius: BorderRadius.circular(Radii.MEDIUM),
      ),
      child: Row(
        children: [
          AppIcon(icon, color: colors.warning),
          const SizedBox(width: Spacing.SM),
          Expanded(child: Text(format_text(message))),
        ],
      ),
    );
  }
}
