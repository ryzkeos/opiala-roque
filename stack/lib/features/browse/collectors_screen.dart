import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/stack_repository.dart';
import '../../core/format/stack_format.dart';
import '../../core/navigation/stack_frame.dart';
import '../../core/state/app_state.dart';
import '../../core/structures/pager.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import 'frame_scaffold.dart';
import 'pager_bar.dart';

class CollectorsScreen extends StatefulWidget {
  const CollectorsScreen({super.key, required this.frame});

  final CollectorsFrame frame;

  @override
  State<CollectorsScreen> createState() => _CollectorsScreenState();
}

class _CollectorsScreenState extends State<CollectorsScreen> {
  late final TextEditingController _search = TextEditingController(
    text: widget.frame.query,
  );
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _on_search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final nav = AppScope.read(context).nav;
      if (nav.top is! CollectorsFrame) return;
      nav.replace_top(CollectorsFrame(page: 1, query: value.trim()));
    });
  }

  void _go_to_page(int page) {
    final nav = AppScope.read(context).nav;
    nav.replace_top(CollectorsFrame(page: page, query: widget.frame.query));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final frame = widget.frame;
    return FrameScaffold(
      title: 'Collectors',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              10,
            ),
            child: TextField(
              controller: _search,
              onChanged: _on_search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search collectors',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear Search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          _on_search('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: AsyncView<CollectorsPage>(
              reload_key: '${frame.page}|${frame.query}',
              load: (refresh) =>
                  state.repository.collectors(frame.page, frame.query, refresh),
              builder: (context, data, refresh) {
                final pager = Pager(
                  total: data.total,
                  page_size: StackRepository.page_size,
                  page: frame.page,
                );
                if (pager.page != frame.page) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _go_to_page(pager.page);
                  });
                }
                if (data.collectors.isEmpty) {
                  return EmptyState(
                    icon: Icons.groups_outlined,
                    title: frame.query.isEmpty ? 'No Collectors Yet' : 'No Match',
                    message: frame.query.isEmpty
                        ? 'Collectors appear here once they sign up in Peso Collector.'
                        : 'No collector name matches your search.',
                  );
                }
                return Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: refresh,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppTheme.page_padding,
                            0,
                            AppTheme.page_padding,
                            16,
                          ),
                          itemCount: data.collectors.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _CollectorRow(collector: data.collectors[index]),
                        ),
                      ),
                    ),
                    PagerBar(
                      pager: pager,
                      noun_one: 'collector',
                      noun_many: 'collectors',
                      on_page: _go_to_page,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectorRow extends StatelessWidget {
  const _CollectorRow({required this.collector});

  final Collector collector;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final nav = AppScope.read(context).nav;
    return AppCard(
      on_tap: () => nav.open(
        CollectorFrame(user_id: collector.id, label: collector.full_name),
      ),
      child: Column(
        children: [
          Row(
            children: [
              UserAvatar(name: collector.full_name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      collector.full_name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    LabelText(
                      '${cells_label(collector.filled_cells, collector.total_cells)} - ${collector.listed} listed',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (collector.is_me) ...[
                const SizedBox(width: 8),
                const StatusChip(label: 'You', tone: ChipTone.accent),
              ],
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: collector.progress,
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(scheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}
