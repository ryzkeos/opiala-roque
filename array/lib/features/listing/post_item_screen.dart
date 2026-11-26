import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/photo_box.dart';

class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key, this.initial_slot});

  final int? initial_slot;

  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

class _PostItemScreenState extends State<PostItemScreen> {
  final GlobalKey<FormState> _form_key = GlobalKey<FormState>();
  final TextEditingController _year = TextEditingController();
  final TextEditingController _series = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _details = TextEditingController();
  late String _denomination;
  late int _slot;
  String _condition = MockData.conditions.first;
  bool _rare = false;
  bool _front_added = false;
  bool _back_added = false;

  @override
  void initState() {
    super.initState();
    _slot = widget.initial_slot ?? 1;
    _denomination = MockData.denominations[_slot];
  }

  @override
  void dispose() {
    _year.dispose();
    _series.dispose();
    _price.dispose();
    _details.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String? _year_rule(String? value) {
    final year = int.tryParse(value ?? '');
    if (year == null || year < 1900 || year > 2100) return 'Enter a valid year';
    return null;
  }

  String? _price_rule(String? value) {
    final price = int.tryParse((value ?? '').replaceAll(',', ''));
    if (price == null || price <= 0) return 'Enter a price';
    return null;
  }

  void _submit({required bool as_draft}) {
    if (!as_draft && !_form_key.currentState!.validate()) return;
    if (!as_draft && !_front_added) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least the front photo.')),
      );
      return;
    }
    final price = int.tryParse(_price.text.replaceAll(',', '')) ?? 0;
    final year = int.tryParse(_year.text) ?? 0;
    final series = _series.text.trim().isEmpty ? 'Unspecified' : _series.text.trim();
    final listing = Listing(
      id: 'u${DateTime.now().millisecondsSinceEpoch}',
      title: year == 0 ? series : '$year $series',
      denomination: _denomination,
      series: series,
      year: year,
      condition: _condition,
      price: price,
      seller_name: 'Juan Dela Cruz',
      slot_index: _slot,
      is_rare: _rare,
      status: as_draft ? ListingStatus.draft : ListingStatus.active,
      notes: _details.text.trim(),
    );
    AppScope.of(context).add_listing(listing);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(as_draft ? 'Saved as draft.' : 'Item posted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Post an item')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.page_padding,
            4,
            AppTheme.page_padding,
            28,
          ),
          child: Form(
            key: _form_key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _photo_slot(
                        label: 'Front',
                        added: _front_added,
                        on_tap: () => setState(() => _front_added = !_front_added),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _photo_slot(
                        label: 'Back',
                        added: _back_added,
                        on_tap: () => setState(() => _back_added = !_back_added),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _labeled(
                        'Denomination',
                        DropdownButtonFormField<String>(
                          value: _denomination,
                          isExpanded: true,
                          items: [
                            for (final d in MockData.denominations)
                              DropdownMenuItem(value: d, child: Text(d)),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _denomination = value;
                              _slot = MockData.denominations.indexOf(value);
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: _labeled(
                        'Year',
                        TextFormField(
                          controller: _year,
                          keyboardType: TextInputType.number,
                          validator: _year_rule,
                          decoration: const InputDecoration(hintText: '1987'),
                        ),
                      ),
                    ),
                  ],
                ),
                _labeled(
                  'Series / edition',
                  TextFormField(
                    controller: _series,
                    validator: _required,
                    decoration: const InputDecoration(hintText: 'New Design Series'),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _labeled(
                        'Condition',
                        DropdownButtonFormField<String>(
                          value: _condition,
                          isExpanded: true,
                          items: [
                            for (final c in MockData.conditions)
                              DropdownMenuItem(value: c, child: Text(c)),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _condition = value);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _labeled(
                        'Array slot',
                        DropdownButtonFormField<int>(
                          value: _slot,
                          isExpanded: true,
                          items: [
                            for (final s in MockData.slots)
                              DropdownMenuItem(value: s.index, child: Text('[${s.index}]')),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _slot = value);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                _labeled(
                  'Selling price (PHP)',
                  TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    validator: _price_rule,
                    decoration: const InputDecoration(
                      hintText: '4,500',
                      prefixText: 'PHP ',
                    ),
                  ),
                ),
                _labeled(
                  'Details / description',
                  TextFormField(
                    controller: _details,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText: 'Serial number, flaws, why it is rare...',
                    ),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _rare,
                  onChanged: (value) => setState(() => _rare = value ?? false),
                  title: const Text('Mark as rare / unique (higher price)'),
                  activeColor: scheme.primary,
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => _submit(as_draft: false),
                  icon: const Icon(Icons.upload_rounded),
                  label: const Text('Post item'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => _submit(as_draft: true),
                  child: const Text('Save as draft'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _labeled(String label, Widget field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          field,
        ],
      ),
    );
  }

  Widget _photo_slot({
    required String label,
    required bool added,
    required VoidCallback on_tap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(_denomination);
    final box = SizedBox(
      height: 130,
      child: added
          ? Stack(
              children: [
                PhotoBox(
                  color: color,
                  width: double.infinity,
                  height: 130,
                  radius: 16,
                  glyph_size: 44,
                  label: label,
                ),
                const Positioned(
                  top: 8,
                  right: 8,
                  child: Icon(Icons.check_circle_rounded, color: Colors.white),
                ),
              ],
            )
          : Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: scheme.primary),
                    const SizedBox(height: 8),
                    Text(
                      '+ Upload $label',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
    final tappable = GestureDetector(onTap: on_tap, child: box);
    if (added) return tappable;
    return DashedBorder(color: scheme.primary.withAlpha(150), child: tappable);
  }
}
