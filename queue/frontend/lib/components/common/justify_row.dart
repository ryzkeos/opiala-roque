import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

class JustifyRow extends StatelessWidget {
  const JustifyRow({super.key, required this.children, this.columns});
  final List<Widget> children;
  final int? columns;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final per_row = max(1, columns ?? children.length);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.SM),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var start = 0; start < children.length; start += per_row)
            Padding(
              padding: EdgeInsets.only(top: start == 0 ? 0 : Spacing.SM),
              child: Row(
                spacing: Spacing.SM,
                children: [
                  for (final child in children.skip(start).take(per_row))
                    Expanded(child: child),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class FillGrid extends StatelessWidget {
  const FillGrid({super.key, required this.children, required this.min_width});
  final List<Widget> children;
  final double min_width;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      final fitting =
          ((limits.maxWidth + Spacing.SM) / (min_width + Spacing.SM)).floor();
      return JustifyRow(
        columns: max(1, min(fitting, children.length)),
        children: children,
      );
    },
  );
}
