import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/item_details_screen.dart';
import '../profile/wishlist_screen.dart';

class _HomeData {
  const _HomeData(this.featured, this.latest);

  final List<Listing> featured;
  final List<Listing> latest;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _filters = [
    'All',
    'Bills',
    'Coins',
    'Rare',
    'Old series',
  ];
  int _filter_index = 0;
  String _query = '';

  Future<_HomeData> _load() async {
    final state = AppScope.read(context);
    final filter = _filters[_filter_index];
    final featured = await state.listings.market(
      exclude_seller: state.user_id,
      query: _query,
      filter: filter,
      rare_only: true,
      limit: 10,
    );
    final latest = await state.listings.market(
      exclude_seller: state.user_id,
      query: _query,
      filter: filter,
      limit: 40,
    );
    return _HomeData(featured, latest);
  }

  void _open(Listing listing) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemDetailsScreen(listing_id: listing.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: 'Wishlist',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WishlistScreen()),
            ),
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          24,
        ),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search denomination, year, series...',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: scheme.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: scheme.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: scheme.primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final selected = i == _filter_index;
                return ChoiceChip(
                  label: Text(_filters[i]),
                  selected: selected,
                  onSelected: (_) => setState(() => _filter_index = i),
                  showCheckmark: false,
                  selectedColor: scheme.primary,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                  side: BorderSide(
                    color: selected ? scheme.primary : scheme.outline,
                  ),
                  shape: const StadiumBorder(),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          DataLoader<_HomeData>(
            load: _load,
            reload_key: (_query, _filter_index),
            builder: (context, data) {
              if (data.latest.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off_rounded,
                  title: _query.isEmpty && _filter_index == 0
                      ? 'No listings yet'
                      : 'No matches',
                  message: _query.isEmpty && _filter_index == 0
                      ? 'Items posted by sellers appear here. Switch to seller in your profile to post one.'
                      : 'Try another search or filter.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data.featured.isNotEmpty) ...[
                    const SectionHeader(title: 'Featured / Rare'),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 198,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: data.featured.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, i) =>
                            _featured_card(data.featured[i]),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  const SectionHeader(title: 'Latest listings'),
                  const SizedBox(height: 10),
                  for (final listing in data.latest) ...[
                    _latest_row(listing),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _featured_card(Listing listing) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(listing.denomination);
    return SizedBox(
      width: 168,
      child: AppCard(
        padding: const EdgeInsets.all(10),
        on_tap: () => _open(listing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                PhotoBox(
                  color: color,
                  height: 96,
                  width: double.infinity,
                  radius: 12,
                  glyph_size: 40,
                  photo: listing.front_photo,
                ),
                const Positioned(
                  top: 8,
                  left: 8,
                  child: StatusChip(label: 'Rare', tone: ChipTone.accent),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: ReservedChip(listing: listing),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${listing.denomination} - ${listing.year}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 2),
            Text(
              format_php(listing.price),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _latest_row(Listing listing) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(listing.denomination);
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => _open(listing),
      child: Row(
        children: [
          PhotoBox(
            color: color,
            width: 72,
            height: 72,
            radius: 12,
            photo: listing.front_photo,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${listing.condition} - Seller: ${short_name(listing.seller_name)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  format_php(listing.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          ReservedChip(listing: listing),
        ],
      ),
    );
  }
}
