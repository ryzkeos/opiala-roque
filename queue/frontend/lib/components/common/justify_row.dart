import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

enum RowJustify { start, center, end, between, around, evenly }

class JustifyRow extends StatelessWidget {
  const JustifyRow({
    super.key,
    required this.justify,
    required this.children,
    this.wrap = false,
  });
  final RowJustify justify;
  final List<Widget> children;
  final bool wrap;

  bool get _is_lone_between =>
      justify == RowJustify.between && children.length == 1;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final applied = _is_lone_between ? RowJustify.center : justify;
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.SM),
      child: SizedBox(
        width: double.infinity,
        child: wrap
            ? Wrap(
                spacing: Spacing.MD,
                runSpacing: Spacing.SM,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: switch (applied) {
                  RowJustify.start => WrapAlignment.start,
                  RowJustify.center => WrapAlignment.center,
                  RowJustify.end => WrapAlignment.end,
                  RowJustify.between => WrapAlignment.spaceBetween,
                  RowJustify.around => WrapAlignment.spaceAround,
                  RowJustify.evenly => WrapAlignment.spaceEvenly,
                },
                children: children,
              )
            : Row(
                spacing: Spacing.MD,
                mainAxisAlignment: switch (applied) {
                  RowJustify.start => MainAxisAlignment.start,
                  RowJustify.center => MainAxisAlignment.center,
                  RowJustify.end => MainAxisAlignment.end,
                  RowJustify.between => MainAxisAlignment.spaceBetween,
                  RowJustify.around => MainAxisAlignment.spaceAround,
                  RowJustify.evenly => MainAxisAlignment.spaceEvenly,
                },
                children: [
                  for (final child in children) Flexible(child: child),
                ],
              ),
      ),
    );
  }
}

class CardGrid extends StatelessWidget {
  const CardGrid({
    super.key,
    required this.children,
    required this.min_width,
    this.justify = RowJustify.center,
  });
  final List<Widget> children;
  final double min_width;
  final RowJustify justify;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      final fitting =
          ((limits.maxWidth + Spacing.MD) / (min_width + Spacing.MD)).floor();
      final columns = max(1, min(fitting, children.length));
      final width = min(
        Sizes.CARD_BASIS,
        (limits.maxWidth - Spacing.MD * (columns - 1)) / columns,
      );
      return JustifyRow(
        justify: justify,
        wrap: true,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
