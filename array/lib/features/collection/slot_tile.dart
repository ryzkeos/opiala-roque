import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/photo_box.dart';

String slot_title(CollectionSlot slot) {
  final is_bill = slot.label.startsWith('PHP');
  return is_bill ? '${slot.label} bill' : slot.label;
}

class SlotTile extends StatelessWidget {
  const SlotTile({
    super.key,
    required this.slot,
    required this.subtitle,
    required this.on_tap,
    this.empty = false,
    this.highlighted = false,
  });

  final CollectionSlot slot;
  final String subtitle;
  final VoidCallback on_tap;
  final bool empty;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(slot.label);
    final background = highlighted ? scheme.primaryContainer : scheme.surface;
    final inner = Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: on_tap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '[${slot.index}]',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Stack(
                  children: [
                    Opacity(
                      opacity: empty ? 0.38 : 1,
                      child: PhotoBox(
                        color: color,
                        width: double.infinity,
                        height: double.infinity,
                        radius: 10,
                        glyph_size: 26,
                      ),
                    ),
                    if (empty)
                      Center(
                        child: Icon(
                          Icons.add_circle_outline_rounded,
                          color: scheme.onSurfaceVariant,
                          size: 26,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    slot_title(slot),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (empty) {
      return DashedBorder(color: scheme.outline, child: inner);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? scheme.primary : scheme.outline,
          width: highlighted ? 2.2 : 1,
        ),
      ),
      child: inner,
    );
  }
}
