import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/seller_row.dart';

class SellersScreen extends StatefulWidget {
  const SellersScreen({super.key});

  @override
  State<SellersScreen> createState() => _SellersScreenState();
}

class _SellersScreenState extends State<SellersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = AppScope.read(context);
      if (state.sellers.isEmpty && !state.sellers_loading) {
        state.refresh_sellers();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final sellers = state.sellers_by_distance();
    Widget body;
    if (state.sellers_loading && sellers.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (state.sellers_error != null && sellers.isEmpty) {
      body = ListView(
        children: [
          EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Sellers Not Loaded',
            message: state.sellers_error!,
            action_label: 'Try Again',
            on_action: state.refresh_sellers,
          ),
        ],
      );
    } else if (sellers.isEmpty) {
      body = ListView(
        children: const [
          EmptyState(
            icon: Icons.storefront_outlined,
            title: 'No Sellers On The Map',
            message:
                'Sellers appear here after they set a meeting point and list an item in Peso Collector.',
          ),
        ],
      );
    } else {
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              0,
              AppTheme.page_padding,
              10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: LabelText(
                    '${sellers.length} ${sellers.length == 1 ? 'Seller' : 'Sellers'}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                LabelText(
                  state.road_ranks.isEmpty ? 'Nearest First' : 'Nearest By Road',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.page_padding,
                0,
                AppTheme.page_padding,
                24,
              ),
              itemCount: sellers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  SellerRow(seller: sellers[index]),
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sellers'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.sellers_loading ? null : state.refresh_sellers,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(onRefresh: state.refresh_sellers, child: body),
    );
  }
}
