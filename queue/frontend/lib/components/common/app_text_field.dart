import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_dialogs.dart';
import 'app_icon.dart';

InputDecoration field_decoration(
  String label, {
  String? error,
  Widget? suffix,
}) => InputDecoration(
  labelText: format_text(label),
  helperText: ' ',
  errorText: error == null ? null : format_text(error),
  errorMaxLines: 2,
  suffixIcon: suffix,
);

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.kind = FieldKind.text,
    this.error,
    this.max_length,
    this.on_submit,
  });
  final String label;
  final TextEditingController controller;
  final FieldKind kind;
  final String? error;
  final int? max_length;
  final VoidCallback? on_submit;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _is_hidden = true;

  @override
  Widget build(BuildContext context) {
    final is_password = is_secret_kind(widget.kind);
    final is_multiline = widget.kind == FieldKind.multiline;
    final keyboard = switch (widget.kind) {
      FieldKind.integer => const TextInputType.numberWithOptions(signed: true),
      FieldKind.postal_code => TextInputType.number,
      FieldKind.money => const TextInputType.numberWithOptions(decimal: true),
      FieldKind.mobile => TextInputType.phone,
      FieldKind.email => TextInputType.emailAddress,
      FieldKind.multiline => TextInputType.multiline,
      _ => TextInputType.text,
    };
    return TextField(
      controller: widget.controller,
      obscureText: is_password && _is_hidden,
      enableSuggestions: !is_password,
      autocorrect: false,
      keyboardType: keyboard,
      minLines: is_multiline ? 3 : 1,
      maxLines: is_multiline ? 5 : 1,
      inputFormatters: [
        if (widget.max_length != null)
          LengthLimitingTextInputFormatter(widget.max_length),
      ],
      onSubmitted: widget.on_submit == null ? null : (_) => widget.on_submit!(),
      decoration: field_decoration(
        widget.label,
        error: widget.error,
        suffix: !is_password
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.kind == FieldKind.password)
                    AppIconButton(
                      'help',
                      label: 'Password Help',
                      on_press: () => show_password_help(context),
                    ),
                  AppIconButton(
                    _is_hidden ? 'eye' : 'eye_off',
                    label: _is_hidden ? 'Show Password' : 'Hide Password',
                    on_press: () => setState(() => _is_hidden = !_is_hidden),
                  ),
                ],
              ),
      ),
    );
  }
}

class PickerField extends StatefulWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.on_tap,
    this.error,
    this.focus_node,
    this.is_expanded = false,
  });
  final String label;
  final String? value;
  final String icon;
  final VoidCallback on_tap;
  final String? error;
  final FocusNode? focus_node;
  final bool is_expanded;

  @override
  State<PickerField> createState() => _PickerFieldState();
}

class _PickerFieldState extends State<PickerField> {
  bool _has_focus = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: widget.is_expanded,
    child: InkWell(
      focusNode: widget.focus_node,
      onTap: widget.on_tap,
      onFocusChange: (has_focus) => setState(() => _has_focus = has_focus),
      borderRadius: BorderRadius.circular(Radii.MEDIUM),
      child: InputDecorator(
        isFocused: _has_focus,
        isEmpty: widget.value == null,
        decoration: field_decoration(
          widget.label,
          error: widget.error,
          suffix: Padding(
            padding: const EdgeInsets.all(Spacing.MD),
            child: AppIcon(widget.icon),
          ),
        ),
        child: widget.value == null
            ? null
            : Text(widget.value!, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}
