import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_button.dart';
import 'app_text_field.dart';
import 'justify_row.dart';
import 'popover.dart';
import 'select_menu.dart';

const _FIRST_YEAR = 2020;
const _LAST_YEAR = 2100;

class DateField extends StatefulWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.on_change,
    this.error,
    this.can_clear = true,
  });
  final String label;
  final String? value;
  final ValueChanged<String?> on_change;
  final String? error;
  final bool can_clear;

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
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
      builder: (_) =>
          _CalendarPanel(value: widget.value, can_clear: widget.can_clear),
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
    icon: 'calendar',
    value: widget.value == null ? null : format_date(widget.value),
    focus_node: _focus,
    is_expanded: _is_open,
    on_tap: _open,
  );
}

class _CalendarPanel extends StatefulWidget {
  const _CalendarPanel({required this.value, required this.can_clear});
  final String? value;
  final bool can_clear;

  @override
  State<_CalendarPanel> createState() => _CalendarPanelState();
}

class _CalendarPanelState extends State<_CalendarPanel> {
  late DateTime _cursor = _start();
  bool _has_grid_focus = false;

  DateTime _today() {
    final now = DateTime.now();
    return DateTime.utc(now.year, now.month, now.day);
  }

  DateTime _start() {
    final value = widget.value;
    return value != null && is_valid_date(value)
        ? DateTime.parse('${value}T00:00:00Z')
        : _today();
  }

  void _move_to(DateTime day) {
    if (day.year < _FIRST_YEAR || day.year > _LAST_YEAR) return;
    setState(() => _cursor = day);
  }

  void _select(DateTime day) => Navigator.of(context).pop((iso_day(day),));

  KeyEventResult _on_key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final steps = {
      LogicalKeyboardKey.arrowLeft: -1,
      LogicalKeyboardKey.arrowRight: 1,
      LogicalKeyboardKey.arrowUp: -7,
      LogicalKeyboardKey.arrowDown: 7,
    };
    if (steps.containsKey(key)) {
      _move_to(_cursor.add(Duration(days: steps[key]!)));
    } else if (key == LogicalKeyboardKey.pageUp) {
      _move_to(add_months(_cursor, -1));
    } else if (key == LogicalKeyboardKey.pageDown) {
      _move_to(add_months(_cursor, 1));
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _select(_cursor);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _day(DateTime day) {
    final colors = AppColors.of(context);
    final is_cursor = day == _cursor;
    final is_selected = iso_day(day) == widget.value;
    return Semantics(
      button: true,
      selected: is_selected,
      focused: is_cursor && _has_grid_focus,
      label: day_label(day),
      excludeSemantics: true,
      onTap: () => _select(day),
      child: InkWell(
        canRequestFocus: false,
        onTap: () => _select(day),
        borderRadius: BorderRadius.circular(Radii.SMALL),
        child: Container(
          height: Sizes.TOUCH_TARGET,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: is_selected ? colors.accent : null,
            border: Border.all(
              color: is_cursor ? colors.accent : Colors.transparent,
              width: _has_grid_focus ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(Radii.SMALL),
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              color: is_selected
                  ? colors.on_accent
                  : day.month == _cursor.month
                  ? colors.text
                  : colors.muted,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = month_grid(_cursor.year, _cursor.month);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            AppIconButton(
              'back',
              label: 'Previous Month',
              on_press: () => _move_to(add_months(_cursor, -1)),
            ),
            Expanded(
              child: JustifyRow(
                justify: RowJustify.center,
                children: [
                  SelectMenu<int>(
                    label: 'Month',
                    value: _cursor.month,
                    options: {
                      for (var i = 0; i < 12; i++) i + 1: SHORT_MONTHS[i],
                    },
                    on_change: (month) =>
                        _move_to(add_months(_cursor, month - _cursor.month)),
                  ),
                  SelectMenu<int>(
                    label: 'Year',
                    value: _cursor.year,
                    options: {
                      for (var y = _FIRST_YEAR; y <= _LAST_YEAR; y++) y: '$y',
                    },
                    on_change: (year) => _move_to(
                      add_months(_cursor, (year - _cursor.year) * 12),
                    ),
                  ),
                ],
              ),
            ),
            AppIconButton(
              'chevron_right',
              label: 'Next Month',
              on_press: () => _move_to(add_months(_cursor, 1)),
            ),
          ],
        ),
        Row(
          children: [
            for (final name in SHORT_WEEKDAYS)
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
        Focus(
          autofocus: true,
          onKeyEvent: _on_key,
          onFocusChange: (has_focus) =>
              setState(() => _has_grid_focus = has_focus),
          child: Column(
            children: [
              for (var week = 0; week < 6; week++)
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(child: _day(days[week * 7 + i])),
                  ],
                ),
            ],
          ),
        ),
        JustifyRow(
          justify: RowJustify.between,
          children: [
            AppButton(
              'Today',
              tone: ButtonTone.secondary,
              on_press: () async => _select(_today()),
            ),
            if (widget.can_clear)
              AppButton(
                'Clear',
                tone: ButtonTone.text,
                on_press: () async =>
                    Navigator.of(context).pop((null as String?,)),
              ),
          ],
        ),
      ],
    );
  }
}
