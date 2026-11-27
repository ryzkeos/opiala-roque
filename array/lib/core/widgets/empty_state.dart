import 'package:flutter/material.dart';

import 'label_text.dart';
import 'marquee_text.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action_label,
    this.on_action,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action_label;
  final VoidCallback? on_action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primaryContainer,
            ),
            child: Icon(icon, size: 34, color: scheme.primary),
          ),
          const SizedBox(height: 16),
          MarqueeText(
            title,
            text_align: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
          ),
          if (action_label != null) ...[
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(160, 46),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              onPressed: on_action,
              child: LabelText(action_label!),
            ),
          ],
        ],
      ),
    );
  }
}
