import 'package:flutter/material.dart';

import '../../core/data/place_repository.dart';
import '../../core/errors/app_exception.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/justify_row.dart';
import '../../core/widgets/label_text.dart';

class MeetingPointScreen extends StatefulWidget {
  const MeetingPointScreen({super.key, this.place});

  final MyPlace? place;

  @override
  State<MeetingPointScreen> createState() => _MeetingPointScreenState();
}

class _MeetingPointScreenState extends State<MeetingPointScreen> {
  final GlobalKey<FormState> _form_key = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final place = widget.place;
    _label = TextEditingController(text: place?.label ?? '');
    _lat = TextEditingController(text: place?.lat.toStringAsFixed(6) ?? '');
    _lng = TextEditingController(text: place?.lng.toStringAsFixed(6) ?? '');
  }

  @override
  void dispose() {
    _label.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  String? _check(String? value, double limit, String name) {
    final number = double.tryParse((value ?? '').trim());
    if (number == null) return 'Enter the $name';
    if (number < -limit || number > limit) return 'Out of range';
    return null;
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form_key.currentState!.validate()) return;
    final state = AppScope.read(context);
    await _run(
      () => state.places.save(
        state.user_id,
        lat: double.parse(_lat.text.trim()),
        lng: double.parse(_lng.text.trim()),
        label: _label.text,
      ),
      'Meeting point saved.',
    );
  }

  Future<void> _clear() async {
    final state = AppScope.read(context);
    await _run(() => state.places.clear(state.user_id), 'Meeting point cleared.');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Meeting Point')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.page_padding,
            4,
            AppTheme.page_padding,
            24,
          ),
          child: Form(
            key: _form_key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field_label('Name'),
                TextFormField(
                  controller: _label,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Mall Entrance',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 16),
                _field_label('Latitude'),
                TextFormField(
                  controller: _lat,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(hintText: 'e.g. 14.7011'),
                  validator: (value) => _check(value, 90, 'latitude'),
                ),
                const SizedBox(height: 16),
                _field_label('Longitude'),
                TextFormField(
                  controller: _lng,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(hintText: 'e.g. 120.9830'),
                  validator: (value) => _check(value, 180, 'longitude'),
                ),
                const SizedBox(height: 12),
                Text(
                  _error ??
                      'Copy the latitude and longitude from any map app. Buyers see this point on the Peso Graph map while you have an item for sale.',
                  style: TextStyle(
                    color: _error == null ? scheme.onSurfaceVariant : scheme.error,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                JustifyRow(
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.check_rounded),
                      label: const LabelText('Save'),
                    ),
                    OutlinedButton.icon(
                      onPressed: (_busy || widget.place == null) ? null : _clear,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const LabelText('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field_label(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LabelText(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
