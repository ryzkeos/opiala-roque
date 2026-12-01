import 'package:flutter/material.dart';

import '../data/models.dart';
import '../errors/app_exception.dart';
import '../format/format_utils.dart';
import '../geo/geo.dart';
import '../state/app_state.dart';
import 'app_card.dart';
import 'empty_state.dart';
import 'fit_row.dart';
import 'label_text.dart';
import 'marquee_text.dart';
import 'user_avatar.dart';

Future<bool> show_seller_sheet(
  BuildContext context, {
  required SellerPlace seller,
  required double? straight_m,
  required bool can_route,
}) async {
  final chosen = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SellerSheet(
      seller: seller,
      straight_m: straight_m,
      can_route: can_route,
    ),
  );
  return chosen ?? false;
}

class SellerSheet extends StatefulWidget {
  const SellerSheet({
    super.key,
    required this.seller,
    required this.straight_m,
    required this.can_route,
  });

  final SellerPlace seller;
  final double? straight_m;
  final bool can_route;

  @override
  State<SellerSheet> createState() => _SellerSheetState();
}

class _SellerSheetState extends State<SellerSheet> {
  List<PlaceItem>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final state = AppScope.read(context);
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final items = await state.authed(
        (token) => state.client.place_items(token, widget.seller.owner_id),
      );
      if (mounted) setState(() => _items = items);
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The items could not be loaded.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final seller = widget.seller;
    final straight = widget.straight_m;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(name: seller.owner_name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      seller.owner_name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    LabelText(
                      seller.place_text,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (straight != null) ...[
                const SizedBox(width: 12),
                LabelText(
                  format_distance(straight),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: _body(),
          ),
          const SizedBox(height: 14),
          FitRow(
            actions: [
              FitAction(
                label: 'Find Path',
                icon: Icons.route_rounded,
                on_pressed: widget.can_route
                    ? () => Navigator.of(context).pop(true)
                    : null,
              ),
              FitAction(
                label: 'Close',
                icon: Icons.close_rounded,
                outlined: true,
                on_pressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          if (!widget.can_route) ...[
            const SizedBox(height: 8),
            Text(
              'Set a start point first. Allow location, or long press the map.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _body() {
    final items = _items;
    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Items Not Loaded',
        message: _error!,
        action_label: 'Try Again',
        on_action: _load,
      );
    }
    if (items == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Nothing For Sale',
        message: 'This seller has no items listed right now.',
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      shrinkWrap: true,
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      item.headline,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    LabelText(
                      title_case(item.condition),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              LabelText(
                item.price_text,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
