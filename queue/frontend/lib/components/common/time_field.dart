import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_text_field.dart';
import 'date_field.dart';
import 'justify_row.dart';
import 'popover.dart';

class TimeField extends StatefulWidget {
  const TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.on_change,
    this.error,
  });
  final String label;
  final String? value;
  final ValueChanged<String?> on_change;
  final String? error;

  @override
  State<TimeField> createState() => _TimeFieldState();
}

class _TimeFieldState extends State<TimeField> {
  final _focus = FocusNode();
  bool _is_open = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() => _is_open = true);
    final result = await show_popover<(String?,)>(
      context,
      label: widget.label,
      builder: (_) => _TimePanel(widget.value),
    );
    if (!mounted) return;
    setState(() => _is_open = false);
    _focus.requestFocus();
    if (result != null) widget.on_change(result.$1);
  }

  @override
  Widget build(BuildContext context) => PickerField(
    label: widget.label,
    error: widget.error,
    icon: 'clock',
    value: widget.value == null ? null : format_time(widget.value),
    focus_node: _focus,
    is_expanded: _is_open,
    on_tap: _open,
  );
}

class _TimePanel extends StatefulWidget {
  const _TimePanel(this.value);
  final String? value;

  @override
  State<_TimePanel> createState() => _TimePanelState();
}

class _TimePanelState extends State<_TimePanel> {
  late int _hour;
  late int _minute;
  late bool _is_pm;

  @override
  void initState() {
    super.initState();
    final (hour, minute) = parse_time(widget.value) ?? (9, 0);
    _hour = hour % 12 == 0 ? 12 : hour % 12;
    _minute = minute;
    _is_pm = hour >= 12;
  }

  Widget _column<T>(
    String label,
    Map<T, String> options,
    T selected,
    ValueChanged<T> on_select,
  ) => Expanded(
    child: Semantics(
      label: label,
      explicitChildNodes: true,
      child: SizedBox(
        height: Sizes.WHEEL_HEIGHT,
        child: ListView(
          children: [
            for (final entry in options.entries)
              ListTile(
                title: Text(entry.value, textAlign: TextAlign.center),
                selected: entry.key == selected,
                onTap: () => setState(() => on_select(entry.key)),
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          _column<int>(
            'Hour',
            {for (var h = 1; h <= 12; h++) h: '$h'},
            _hour,
            (value) => _hour = value,
          ),
          _column<int>(
            'Minute',
            {for (var m = 0; m < 60; m += 5) m: m.toString().padLeft(2, '0')},
            _minute,
            (value) => _minute = value,
          ),
          _column<bool>(
            'AM or PM',
            const {false: 'AM', true: 'PM'},
            _is_pm,
            (value) => _is_pm = value,
          ),
        ],
      ),
      JustifyRow(
        justify: RowJustify.between,
        children: [
          AppButton(
            'Clear',
            tone: ButtonTone.text,
            on_press: () async => Navigator.of(context).pop((null as String?,)),
          ),
          AppButton(
            'Done',
            on_press: () async =>
                Navigator.of(context)
                    .pop((to_24_hour(_hour, _minute, _is_pm),)),
          ),
        ],
      ),
    ],
  );
}

class DateTimeField extends StatefulWidget {
  const DateTimeField({
    super.key,
    required this.date_label,
    required this.time_label,
    required this.value,
    required this.on_change,
    this.error,
  });
  final String date_label;
  final String time_label;
  final String? value;
  final ValueChanged<String?> on_change;
  final String? error;

  @override
  State<DateTimeField> createState() => _DateTimeFieldState();
}

class _DateTimeFieldState extends State<DateTimeField> {
  String? _date;
  String? _time;

  @override
  void initState() {
    super.initState();
    _read_value();
  }

  @override
  void didUpdateWidget(DateTimeField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && widget.value != null) _read_value();
  }

  void _read_value() {
    final parts = widget.value?.split('T');
    if (parts == null || parts.length != 2) return;
    _date = parts[0];
    _time = parts[1];
  }

  void _emit() => widget.on_change(
    _date == null || _time == null ? null : '${_date}T$_time',
  );

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: DateField(
          label: widget.date_label,
          value: _date,
          error: widget.error,
          on_change: (date) {
            setState(() => _date = date);
            _emit();
          },
        ),
      ),
      const SizedBox(width: Spacing.MD),
      Expanded(
        child: TimeField(
          label: widget.time_label,
          value: _time,
          on_change: (time) {
            setState(() => _time = time);
            _emit();
          },
        ),
      ),
    ],
  );
}
