import 'package:flutter/material.dart';

import 'app_card.dart';
import 'label_text.dart';

class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.label,
    required this.icon,
    this.on_tap,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? on_tap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      on_tap: on_tap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: destructive ? scheme.error : scheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: LabelText(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: destructive ? scheme.error : scheme.onSurface,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
