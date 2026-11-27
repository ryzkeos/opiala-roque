import 'package:flutter/material.dart';

import 'justify_row.dart';

class FilterPills extends StatelessWidget {
  const FilterPills({
    super.key,
    required this.labels,
    required this.selected,
    required this.on_selected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> on_selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return JustifyRow(
      gap: 8,
      children: [
        for (var i = 0; i < labels.length; i++)
          Material(
            color: i == selected ? scheme.primary : scheme.surface,
            shape: StadiumBorder(
              side: BorderSide(
                color: i == selected ? scheme.primary : scheme.outline,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => on_selected(i),
              child: Container(
                height: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  labels[i],
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: i == selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
