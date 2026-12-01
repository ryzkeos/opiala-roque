import 'package:flutter/material.dart';

import '../../core/navigation/catalog_navigator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/fit_button.dart';

class StackBar extends StatelessWidget {
  const StackBar({super.key, required this.nav, required this.on_stack});

  final CatalogNavigator nav;
  final VoidCallback on_stack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final previous = nav.previous;
    final next = nav.next;
    return Material(
      color: scheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outline)),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          10,
          AppTheme.page_padding,
          10,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Tooltip(
                message: previous == null ? 'Nothing Behind' : previous.title,
                child: FitButton(
                  label: 'Prev',
                  icon: Icons.arrow_back_rounded,
                  outlined: true,
                  on_pressed: nav.can_back ? nav.back : null,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Tooltip(
                message: 'Open Stack',
                child: Material(
                  color: scheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppTheme.radius_control,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: on_stack,
                    child: SizedBox(
                      height: 52,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.layers_rounded, color: scheme.onPrimary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              nav.can_forward
                                  ? '${nav.depth}+${nav.forward_depth}'
                                  : '${nav.depth}',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Tooltip(
                message: next == null ? 'Nothing Ahead' : next.title,
                child: FitButton(
                  label: 'Forward',
                  icon: Icons.arrow_forward_rounded,
                  outlined: true,
                  on_pressed: nav.can_forward ? nav.forward : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
