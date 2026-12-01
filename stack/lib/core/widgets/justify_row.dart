import 'package:flutter/material.dart';

class JustifyRow extends StatelessWidget {
  const JustifyRow({super.key, required this.children, this.gap = 10});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final items = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          if (i > 0) items.add(SizedBox(width: gap));
          items.add(Expanded(child: children[i]));
        }
        final theme = Theme.of(context);
        const min_size = WidgetStatePropertyAll(Size(0, 52));
        return Theme(
          data: theme.copyWith(
            filledButtonTheme: FilledButtonThemeData(
              style: (theme.filledButtonTheme.style ?? const ButtonStyle())
                  .copyWith(minimumSize: min_size),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: (theme.outlinedButtonTheme.style ?? const ButtonStyle())
                  .copyWith(minimumSize: min_size),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: IntrinsicWidth(
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: items,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
