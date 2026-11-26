import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/item_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _filters = ['All', 'Bills', 'Coins', 'Rare', 'Old series'];
  int _filter_index = 0;
  String _query = '';

  List<Listing> _featured() => [
        MockData.featured_one(),
        MockData.featured_two(),
      ];

  bool _matches(Listing listing) {
    final needle = _query.trim().toLowerCase();
    if (needle.isNotEmpty) {
      final haystack =
          '${listing.denomination} ${listing.year} ${listing.series} ${listing.title}'
              .toLowerCase();
      if (!haystack.contains(needle)) return false;
    }
    switch (_filters[_filter_index]) {
      case 'Bills':
        return !listing.denomination.contains('coin');
      case 'Coins':
        return listing.denomination.contains('coin');
      case 'Rare':
        return listing.is_rare;
      case 'Old series':
        return listing.year < 2000;
      default:
        return true;
    }
  }

  void _open(Listing listing) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ItemDetailsScreen(listing: listing)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final featured = _featured().where(_matches).toList();
    final latest = MockData.latest_listings().where(_matches).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.favorite_border_rounded)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.shopping_cart_outlined)),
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
          const SectionHeader(title: 'Featured / Rare'),
          const SizedBox(height: 10),
          if (featured.isEmpty)
            _empty_note('No featured items match.')
          else
            Row(
              children: [
                for (var i = 0; i < featured.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: _featured_card(featured[i])),
                ],
                if (featured.length == 1) const Spacer(),
              ],
            ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Latest listings'),
          const SizedBox(height: 10),
          if (latest.isEmpty)
            _empty_note('No listings match.')
          else
            for (final listing in latest) ...[
              _latest_row(listing),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _empty_note(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }

  Widget _featured_card(Listing listing) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(listing.denomination);
    return AppCard(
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
              ),
              const Positioned(
                top: 8,
                left: 8,
                child: StatusChip(label: 'Rare', tone: ChipTone.accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${listing.denomination} - ${listing.year}',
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
          PhotoBox(color: color, width: 72, height: 72, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${listing.denomination} - ${listing.title}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  '${listing.condition} - Seller: ${listing.seller_name}',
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
        ],
      ),
    );
  }
}
