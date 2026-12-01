import 'package:flutter/material.dart';

class FitScope extends InheritedWidget {
  const FitScope({super.key, required this.cell_width, required super.child});

  final double cell_width;

  static double? maybe_of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<FitScope>()
        ?.cell_width;
  }

  @override
  bool updateShouldNotify(FitScope old_widget) {
    return old_widget.cell_width != cell_width;
  }
}

class FitRow extends StatelessWidget {
  const FitRow({super.key, required this.children, this.gap = 10});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = children.length;
        final cell = count == 0
            ? 0.0
            : (constraints.maxWidth - gap * (count - 1)) / count;
        final items = <Widget>[];
        for (var i = 0; i < count; i++) {
          if (i > 0) items.add(SizedBox(width: gap));
          items.add(Expanded(child: children[i]));
        }
        return FitScope(
          cell_width: cell,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            ),
          ),
        );
      },
    );
  }
}
