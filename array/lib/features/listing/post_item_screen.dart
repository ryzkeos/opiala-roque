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

class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key, this.initial_slot, this.listing});

  final int? initial_slot;
  final Listing? listing;

  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

class _PostItemScreenState extends State<PostItemScreen> {
  final GlobalKey<FormState> _form_key = GlobalKey<FormState>();
  late final TextEditingController _year;
  late final TextEditingController _series;
  late final TextEditingController _price;
  late final TextEditingController _serial;
  late final TextEditingController _details;
  late String _denomination;
  late String _condition;
  late bool _rare;
  String? _front;
  String? _back;
  final List<String> _new_files = [];
  final List<String> _replaced = [];
  bool _saved = false;
  bool _busy = false;
  bool _slots_loaded = false;
  Set<int> _taken = {};

  bool get _editing => widget.listing != null;

  int get _slot => Slots.index_of(_denomination);

  @override
  void initState() {
    super.initState();
    final listing = widget.listing;
    _year = TextEditingController(
      text: listing == null ? '' : '${listing.year}',
    );
    _series = TextEditingController(text: listing?.series ?? '');
    _price = TextEditingController(
      text: listing == null ? '' : '${listing.price}',
    );
    _serial = TextEditingController(text: listing?.serial ?? '');
    _details = TextEditingController(text: listing?.notes ?? '');
    final start_slot = widget.initial_slot ?? 1;
    _denomination =
        listing?.denomination ??
        Slots.all[start_slot < 0 || start_slot >= Slots.all.length ? 1 : start_slot]
            .label;
    _condition = listing?.condition ?? Slots.conditions.first;
    _rare = listing?.is_rare ?? false;
    _front = listing?.front_photo;
    _back = listing?.back_photo;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_slots_loaded) {
      _slots_loaded = true;
      _load_slots();
    }
  }

  Future<void> _load_slots() async {
    final state = AppScope.read(context);
    final items = await state.listings.own_slot_items(state.user_id);
    if (!mounted) return;
    final own_slot = widget.listing?.slot_index;
    final taken = {
      for (final entry in items.entries)
        if (entry.key != own_slot) entry.key,
    };
    setState(() {
      _taken = taken;
      if (!_editing && taken.contains(_slot)) {
        final free = Slots.all.where((slot) => !taken.contains(slot.index));
        if (free.isNotEmpty) _denomination = free.first.label;
      }
    });
  }

  @override
  void dispose() {
    _year.dispose();
    _series.dispose();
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

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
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

  Future<void> _submit({required bool as_draft}) async {
    if (!_form_key.currentState!.validate()) return;
    if (!as_draft && _front == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least the front photo.')),
      );
      return;
    }
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.listing;
    ListingStatus status;
    if (existing != null && existing.status != ListingStatus.draft) {
      status = existing.status;
    } else {
      status = as_draft ? ListingStatus.draft : ListingStatus.active;
    }
    if (_taken.contains(_slot)) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Slot [$_slot] already holds one of your items. Pick a free slot.',
          ),
        ),
      );
      return;
    }
    final input = ListingInput(
      denomination: _denomination,
      slot_index: _slot,
      year: int.parse(_year.text.trim()),
      series: _series.text.trim(),
      condition: _condition,
      price: int.parse(_price.text.replaceAll(',', '').trim()),
      serial: _serial.text.trim(),
      notes: _details.text.trim(),
      is_rare: _rare,
      status: status,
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
      final message = existing != null && status != ListingStatus.draft
          ? 'Changes saved.'
          : (status == ListingStatus.draft ? 'Saved as draft.' : 'Item posted.');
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
    final existing = widget.listing;
    final is_draft_edit = existing != null && existing.status == ListingStatus.draft;
    final plain_edit = existing != null && existing.status != ListingStatus.draft;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Listing' : 'Post an Item')),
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
                            for (final label in Slots.labels)
                              DropdownMenuItem(
                                value: label,
                                enabled: !_taken.contains(Slots.index_of(label)),
                                child: LabelText(
                                  _taken.contains(Slots.index_of(label))
                                      ? '${title_case(label)} (Taken)'
                                      : title_case(label),
                                ),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _denomination = value);
                            }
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
                  'Series / Edition',
                  TextFormField(
                    controller: _series,
                    validator: _required,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'New Design Series',
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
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
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: _labeled(
                        'Array Slot',
                        Container(
                          height: 56,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radius_control,
                            ),
                            border: Border.all(color: scheme.outline),
                          ),
                          child: LabelText(
                            '[$_slot]',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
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
                FilledButton.icon(
                  onPressed: _busy ? null : () => _submit(as_draft: false),
                  icon: Icon(
                    plain_edit ? Icons.check_rounded : Icons.upload_rounded,
                  ),
                  label: LabelText(plain_edit ? 'Save Changes' : 'Post Item'),
                ),
                if (!plain_edit) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _busy ? null : () => _submit(as_draft: true),
                    child: LabelText(is_draft_edit ? 'Save Draft' : 'Save as Draft'),
                  ),
                ],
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
                color: AppColors.for_denomination(_denomination),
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
