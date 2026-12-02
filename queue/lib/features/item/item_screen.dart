import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/errors/app_exception.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/details_table.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import 'join_sheet.dart';
import 'line_panel.dart';

class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.item_id});

  final int item_id;

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  PhotoSide _side = PhotoSide.front;
  bool _busy = false;
  int _version = 0;
  LineInfo? _override;

  Future<void> _act(Future<LineInfo> Function(String token) call) async {
    final state = AppScope.read(context);
    setState(() => _busy = true);
    try {
      final line = await state.run(call);
      if (!mounted) return;
      setState(() {
        _override = line;
        _version++;
      });
      state.refresh();
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Item')),
      body: AsyncView<ItemDetail>(
        reload_key: '${widget.item_id}-$_version',
        load: (_) => state.run((token) async {
          final detail = await state.client.get_item(token, widget.item_id);
          return detail;
        }),
        builder: (context, detail, refresh) {
          final item = detail.item;
          final line = _override ?? detail.line;
          final scheme = Theme.of(context).colorScheme;
          final entry = line.my_entry;
          final in_line = line.is_live;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _override = null);
              await refresh();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.page_padding,
                4,
                AppTheme.page_padding,
                28,
              ),
              children: [
                ItemPhoto(item: item, side: _side, height: 200),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('Front'),
                      selected: _side == PhotoSide.front,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _side = PhotoSide.front),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Back'),
                      selected: _side == PhotoSide.back,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _side = PhotoSide.back),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                MarqueeText(
                  '${title_case(item.denomination)} ${item.year}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MarqueeText(
                        format_price(item.price),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    if (item.is_rare) ...[
                      const StatusChip(label: 'Rare', tone: ChipTone.accent),
                      const SizedBox(width: 8),
                    ],
                    StatusChip(
                      label: item.is_swap ? 'Swap' : 'Sale',
                      tone: ChipTone.info,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LinePanel(line: line),
                const SizedBox(height: 14),
                DetailsTable(
                  rows: [
                    MapEntry('Seller', item.owner_name),
                    MapEntry('Series', item.series),
                    MapEntry('Condition', title_case(item.condition)),
                    if (item.serial.isNotEmpty)
                      MapEntry('Serial No.', item.serial),
                  ],
                ),
                if (item.notes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Notes: ${item.notes}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FitRow(
                  children: [
                    if (!in_line && !line.has_availed)
                      FitButton(
                        label: 'Join Line',
                        icon: Icons.group_add_outlined,
                        busy: _busy,
                        on_pressed: () async {
                          final request = await show_join_sheet(context, item);
                          if (request == null || !mounted) return;
                          await _act(
                            (token) => state.client.join_line(
                              token,
                              item.id,
                              message: request.message,
                              offer: request.offer,
                            ),
                          );
                        },
                      ),
                    if (line.has_turn)
                      FitButton(
                        label: 'Open App',
                        icon: Icons.open_in_new_rounded,
                        on_pressed: () => state.client.open_array(),
                      ),
                    if (in_line && entry != null)
                      FitButton(
                        label: 'Leave Line',
                        icon: Icons.logout_rounded,
                        outlined: true,
                        destructive: true,
                        busy: _busy,
                        on_pressed: () => _act(
                          (token) => state.client.leave_line(token, item.id),
                        ),
                      ),
                    if (line.has_availed)
                      FitButton(
                        label: 'Open App',
                        icon: Icons.open_in_new_rounded,
                        on_pressed: () => state.client.open_array(),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
