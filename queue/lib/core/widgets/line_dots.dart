import 'package:flutter/material.dart';

import '../structures/line_view.dart';

class LineDots extends StatelessWidget {
  const LineDots({super.key, required this.view, this.max_dots = 14});

  final LineView view;
  final int max_dots;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final slots = view.queue.take(max_dots).toList();
    if (slots.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 4.0;
        final size = ((constraints.maxWidth - gap * (slots.length - 1)) /
                slots.length)
            .clamp(6.0, 22.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: slots[i].is_me ? scheme.primary : scheme.surface,
                  border: Border.all(
                    color: slots[i].is_me ? scheme.primary : scheme.outline,
                    width: 2,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
