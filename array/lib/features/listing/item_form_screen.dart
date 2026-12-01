import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/errors/app_exception.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/storage/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/photo_source_sheet.dart';

enum _Mode { keep, sale, swap }

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({
    super.key,
    this.slot_index,
    this.series_index,
    this.listing,
  }) : assert(listing != null || (slot_index != null && series_index != null));

  final int? slot_index;
  final int? series_index;
  final Listing? listing;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final GlobalKey<FormState> _form_key = GlobalKey<FormState>();
  late final TextEditingController _year;
  late final TextEditingController _series_text;
  late final TextEditingController _price;
  late final TextEditingController _serial;
  late final TextEditingController _details;
  late String _condition;
  String? _series_value;
  late bool _rare;
  late _Mode _mode;
  String? _front;
  String? _back;
  final List<String> _new_files = [];
  final List<String> _replaced = [];
  bool _saved = false;
  bool _busy = false;

  bool get _editing => widget.listing != null;

  int get _slot_index => widget.listing?.slot_index ?? widget.slot_index!;

  int get _series_index => widget.listing?.series_index ?? widget.series_index!;

  CollectionSlot get _slot => Slots.all[_slot_index];

  @override
  void initState() {
    super.initState();
    final listing = widget.listing;
    _year = TextEditingController(
      text: listing == null ? '' : '${listing.year}',
    );
    _series_text = TextEditingController(
      text: listing != null && !_slot.has_series_options ? listing.series : '',
    );
    _series_value = listing != null && _slot.has_series_options
        ? listing.series
        : null;
    _price = TextEditingController(
      text: listing == null || listing.price <= 0 ? '' : '${listing.price}',
    );
    _serial = TextEditingController(text: listing?.serial ?? '');
    _details = TextEditingController(text: listing?.notes ?? '');
    _condition = listing?.condition ?? Slots.conditions.first;
    _rare = listing?.is_rare ?? false;
    _front = listing?.front_photo;
    _back = listing?.back_photo;
    if (listing != null && listing.status == ListingStatus.active) {
      _mode = listing.is_swap ? _Mode.swap : _Mode.sale;
    } else {
      _mode = _Mode.keep;
    }
  }

  @override
  void dispose() {
    _year.dispose();
    _series_text.dispose();
    _price.dispose();
    _serial.dispose();
    _details.dispose();
    if (!_saved) {
      for (final name in _new_files) {
        PhotoStore.delete(name);
      }
    }
    super.dispose();
  }

  String get _series_final => _slot.has_series_options
      ? (_series_value ?? '')
      : _series_text.text.trim();

  String? _series_rule(String? value) {
    if (_series_final.isEmpty) return 'Choose a series';
    return null;
  }

  String? _year_rule(String? value) {
    final year = int.tryParse(value ?? '');
    if (year == null || year < 1900 || year > DateTime.now().year) {
      return 'Enter a valid year';
    }
    return null;
  }

  String? _price_rule(String? value) {
    if (_mode != _Mode.sale) return null;
    final price = int.tryParse((value ?? '').replaceAll(',', '').trim());
    if (price == null || price <= 0) return 'Enter a price';
    return null;
  }

  Future<void> _pick(bool front) async {
    final name = await pick_photo(context);
    if (name == null || !mounted) return;
    _new_files.add(name);
    setState(() {
      final old = front ? _front : _back;
      if (old != null && !_new_files.contains(old)) _replaced.add(old);
      if (front) {
        _front = name;
      } else {
        _back = name;
      }
    });
  }

  void _remove(bool front) {
    setState(() {
      final old = front ? _front : _back;
      if (old != null && !_new_files.contains(old)) _replaced.add(old);
      if (front) {
        _front = null;
      } else {
        _back = null;
      }
    });
  }

  Future<void> _submit() async {
    if (!_form_key.currentState!.validate()) return;
    if (_mode != _Mode.keep && _front == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a front photo to list this item.')),
      );
      return;
    }
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.listing;
    final price = _mode == _Mode.sale
        ? int.parse(_price.text.replaceAll(',', '').trim())
        : 0;
    final input = ListingInput(
      denomination: _slot.label,
      slot_index: _slot_index,
      series_index: _series_index,
      year: int.parse(_year.text.trim()),
      series: _series_final,
      condition: _condition,
      price: price,
      offer: _mode == _Mode.swap ? ListingOffer.swap : ListingOffer.sale,
      serial: _serial.text.trim(),
      notes: _details.text.trim(),
      is_rare: _rare,
      status: _mode == _Mode.keep
          ? ListingStatus.collected
          : ListingStatus.active,
      front_photo: _front,
      back_photo: _back,
    );
    setState(() => _busy = true);
    try {
      if (existing == null) {
        await state.listings.add(state.user_id, input);
      } else {
        await state.listings.update(existing.id, input);
      }
      _saved = true;
      for (final name in _replaced) {
        await PhotoStore.delete(name);
      }
      final message = existing == null
          ? 'Added to your collection.'
          : 'Changes saved.';
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        messenger.showSnackBar(SnackBar(content: Text('Could not save: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Item' : 'Add to Collection')),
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
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radius_control),
                    border: Border.all(color: scheme.primary.withAlpha(90)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.grid_view_rounded, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: LabelText(
                          _slot.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _photo_slot(
                        label: 'Front',
                        name: _front,
                        on_pick: () => _pick(true),
                        on_remove: () => _remove(true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _photo_slot(
                        label: 'Back',
                        name: _back,
                        on_pick: () => _pick(false),
                        on_remove: () => _remove(false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_slot.has_series_options)
                  _labeled(
                    'Series',
                    DropdownButtonFormField<String>(
                      value: _series_value,
                      isExpanded: true,
                      hint: const LabelText('Choose a Series'),
                      validator: _series_rule,
                      items: [
                        for (final value in {
                          ..._slot.series_options,
                          if (_series_value != null) _series_value!,
                        })
                          DropdownMenuItem(
                            value: value,
                            child: LabelText(value),
                          ),
                      ],
                      onChanged: (value) => setState(() => _series_value = value),
                    ),
                  )
                else
                  _labeled(
                    'Series or Issue',
                    TextFormField(
                      controller: _series_text,
                      validator: _series_rule,
                      decoration: const InputDecoration(
                        hintText: 'Name of the issue',
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 6,
                      child: _labeled(
                        'Condition',
                        DropdownButtonFormField<String>(
                          value: _condition,
                          isExpanded: true,
                          items: [
                            for (final value in Slots.conditions)
                              DropdownMenuItem(
                                value: value,
                                child: LabelText(title_case(value)),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _condition = value);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                _labeled(
                  'Serial Number (optional)',
                  TextFormField(
                    controller: _serial,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(hintText: 'AB 123456'),
                  ),
                ),
                _labeled(
                  'Details / Description',
                  TextFormField(
                    controller: _details,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText: 'Flaws, why it is rare...',
                    ),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _rare,
                  onChanged: (value) => setState(() => _rare = value ?? false),
                  title: const LabelText('Mark as Rare / Unique'),
                  activeColor: scheme.primary,
                ),
                const SizedBox(height: 8),
                _labeled(
                  'Visibility',
                  SegmentedButton<_Mode>(
                    showSelectedIcon: false,
                    expandedInsets: EdgeInsets.zero,
                    segments: const [
                      ButtonSegment(value: _Mode.keep, label: LabelText('Keep')),
                      ButtonSegment(
                        value: _Mode.sale,
                        label: LabelText('For Sale'),
                      ),
                      ButtonSegment(
                        value: _Mode.swap,
                        label: LabelText('For Swap'),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (selection) =>
                        setState(() => _mode = selection.first),
                  ),
                ),
                if (_mode == _Mode.keep)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Kept items are not for sale. They only show on your profile.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                if (_mode == _Mode.sale)
                  _labeled(
                    'Selling Price (PHP)',
                    TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      validator: _price_rule,
                      decoration: const InputDecoration(
                        hintText: '4500',
                        prefixText: 'PHP ',
                      ),
                    ),
                  ),
                if (_mode == _Mode.swap)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Buyers will chat you to propose a swap.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: LabelText(_editing ? 'Save Changes' : 'Add to Collection'),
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
            child: LabelText(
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
    required String? name,
    required VoidCallback on_pick,
    required VoidCallback on_remove,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (name != null) {
      return SizedBox(
        height: 130,
        child: Stack(
          children: [
            GestureDetector(
              onTap: on_pick,
              child: PhotoBox(
                color: AppColors.for_denomination(_slot.label),
                width: double.infinity,
                height: 130,
                radius: 16,
                photo: name,
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: on_remove,
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.close_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: LabelText(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return DashedBorder(
      color: scheme.primary.withAlpha(150),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: on_pick,
          child: SizedBox(
            height: 130,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: scheme.primary),
                  const SizedBox(height: 8),
                  LabelText(
                    '+ Add $label',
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
        ),
      ),
    );
  }
}
