import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../services/api_client.dart';
import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_dialogs.dart';
import 'app_icon.dart';
import 'app_text_field.dart';
import 'toast.dart';

class DynamicForm extends StatefulWidget {
  const DynamicForm({
    super.key,
    required this.specs,
    required this.submit_label,
    required this.on_submit,
    this.initial = const {},
    this.option_labels = const {},
    this.footer = const [],
    this.consent_label,
    this.tone = ButtonTone.primary,
  });
  final List<FieldSpec> specs;
  final String submit_label;
  final Future<void> Function(Map<String, Object?> values) on_submit;
  final Map<String, Object?> initial;
  final Map<String, Map<String, String>> option_labels;
  final List<Widget> footer;
  final String? consent_label;
  final ButtonTone tone;

  @override
  State<DynamicForm> createState() => _DynamicFormState();
}

class _DynamicFormState extends State<DynamicForm> {
  final _controllers = <String, TextEditingController>{};
  final _values = <String, Object?>{};
  Map<String, String> _errors = {};
  bool _has_consent = false;

  bool _is_typed(FieldSpec spec) => !const [
    FieldKind.choice,
    FieldKind.boolean,
    FieldKind.date,
  ].contains(spec.kind);

  @override
  void initState() {
    super.initState();
    for (final spec in widget.specs) {
      final value = widget.initial[spec.key];
      if (_is_typed(spec)) {
        _controllers[spec.key] = TextEditingController(
          text: value == null
              ? ''
              : spec.kind == FieldKind.money && value is int
              ? money_input(value)
              : '$value',
        );
      } else if (spec.kind == FieldKind.boolean) {
        _values[spec.key] = value == true || value == 1;
      } else {
        _values[spec.key] = value;
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, Object?> _collect() {
    final result = <String, Object?>{..._values};
    for (final spec in widget.specs.where(_is_typed)) {
      final raw = _controllers[spec.key]!.text;
      final text = is_secret_kind(spec.kind) ? raw : raw.trim();
      if (text.isEmpty) {
        result[spec.key] = null;
      } else if (spec.kind == FieldKind.money) {
        result[spec.key] = parse_money(text) ?? text;
      } else if (spec.kind == FieldKind.integer) {
        result[spec.key] = int.tryParse(text) ?? text;
      } else {
        result[spec.key] = text;
      }
    }
    return result;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final input = _collect();
    try {
      final cleaned = validate_fields(widget.specs, input);
      if (widget.consent_label != null && !_has_consent) {
        setState(() => _errors = {'consent': 'Accept this to continue'});
        return;
      }
      setState(() => _errors = {});
      await widget.on_submit({
        ...cleaned,
        if (widget.consent_label != null) 'consent': true,
      });
    } on ValidationError catch (error) {
      if (mounted) setState(() => _errors = error.fields);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errors = error.fields);
      final is_shown = error.fields.keys.any(
        (key) => widget.specs.any((spec) => spec.key == key),
      );
      if (!is_shown) {
        show_toast(
          context,
          error.fields.values.firstOrNull ?? error.message,
          is_error: true,
        );
      }
    }
  }

  Future<void> _pick_choice(FieldSpec spec) async {
    final labels = widget.option_labels[spec.key];
    final picked = await show_app_modal<String>(
      context,
      title: spec.label,
      builder: (modal_context) => Column(
        children: [
          for (final option in spec.options)
            ListTile(
              title: Text(labels?[option] ?? label_of(option)),
              selected: _values[spec.key] == option,
              trailing: _values[spec.key] == option
                  ? const AppIcon('check')
                  : null,
              onTap: () => Navigator.of(modal_context).pop(option),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _values[spec.key] = picked);
  }

  Future<void> _pick_date(FieldSpec spec) async {
    final current = DateTime.tryParse('${_values[spec.key] ?? ''}');
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _values[spec.key] = iso_day(picked));
    }
  }

  Widget _field(FieldSpec spec) {
    final label = spec.required ? spec.label : '${spec.label} (Optional)';
    final error = _errors[spec.key];
    final value = _values[spec.key];
    switch (spec.kind) {
      case FieldKind.choice:
        return PickerField(
          label: label,
          error: error,
          icon: 'chevron_down',
          value: value == null
              ? null
              : widget.option_labels[spec.key]?['$value'] ?? label_of('$value'),
          on_tap: () => _pick_choice(spec),
        );
      case FieldKind.date:
        return PickerField(
          label: label,
          error: error,
          icon: 'calendar',
          value: value == null ? null : format_date(value),
          on_tap: () => _pick_date(spec),
        );
      case FieldKind.boolean:
        return SwitchListTile(
          title: Text(format_text(spec.label)),
          value: value == true,
          onChanged: (next) => setState(() => _values[spec.key] = next),
        );
      default:
        return AppTextField(
          label: label,
          error: error,
          kind: spec.kind,
          max_length: spec.max_length,
          controller: _controllers[spec.key]!,
        );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final spec in widget.specs)
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.XS),
          child: _field(spec),
        ),
      ...widget.footer,
      if (widget.consent_label != null)
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          value: _has_consent,
          title: Text(widget.consent_label!),
          subtitle: _errors['consent'] == null
              ? null
              : Text(
                  format_text(_errors['consent']!),
                  style: TextStyle(color: AppColors.of(context).error),
                ),
          onChanged: (next) => setState(() => _has_consent = next ?? false),
        ),
      const SizedBox(height: Spacing.SM),
      AppButton(widget.submit_label, tone: widget.tone, on_press: _submit),
    ],
  );
}

Future<bool> show_form_modal(
  BuildContext context, {
  required String title,
  required List<FieldSpec> specs,
  required String submit_label,
  required Future<void> Function(Map<String, Object?> values) on_submit,
  Map<String, Object?> initial = const {},
  Map<String, Map<String, String>> option_labels = const {},
  ButtonTone tone = ButtonTone.primary,
}) async {
  final result = await show_app_modal<bool>(
    context,
    title: title,
    builder: (modal_context) => DynamicForm(
      specs: specs,
      submit_label: submit_label,
      initial: initial,
      option_labels: option_labels,
      tone: tone,
      on_submit: (values) async {
        await on_submit(values);
        if (modal_context.mounted) Navigator.of(modal_context).pop(true);
      },
    ),
  );
  return result ?? false;
}
