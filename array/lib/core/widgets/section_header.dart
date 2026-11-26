import 'package:flutter/material.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action_label,
    this.on_action,
  });

  final String title;
  final String? action_label;
  final VoidCallback? on_action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(title, style: text.titleMedium)),
        if (action_label != null)
          TextButton(onPressed: on_action, child: Text(action_label!)),
      ],
    );
  }
}
