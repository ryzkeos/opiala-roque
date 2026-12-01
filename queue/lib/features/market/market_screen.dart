import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_pills.dart';
import '../item/item_screen.dart';
import 'item_row.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  int _filter = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Item item) {
    if (_filter == 1) return item.slot_index < 6;
    if (_filter == 2) return item.slot_index >= 6 && item.slot_index < 10;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Market')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              10,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search Pesos',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                FilterPills(
                  labels: const ['All', 'Bills', 'Coins'],
                  selected: _filter,
                  on_selected: (value) => setState(() => _filter = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<Item>>(
              reload_key: '$_query-${state.refresh_tick}',
              load: (_) => state.run(
                (token) =>
                    state.client.list_items(token, query: _query, limit: 100),
              ),
              builder: (context, items, refresh) {
                final shown = items.where(_matches).toList();
                return RefreshIndicator(
                  onRefresh: refresh,
                  child: shown.isEmpty
                      ? ListView(
                          children: const [
                            EmptyState(
                              icon: Icons.storefront_outlined,
                              title: 'Nothing Listed',
                              message:
                                  'No one is selling this right now. Check back soon.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppTheme.page_padding,
                            0,
                            AppTheme.page_padding,
                            24,
                          ),
                          itemCount: shown.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = shown[index];
                            return ItemRow(
                              item: item,
                              on_tap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ItemScreen(item_id: item.id),
                                ),
                              ),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
