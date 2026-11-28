import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';
import 'app_button.dart';
import 'justify_row.dart';

Future<T?> show_app_modal<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  Widget content(BuildContext modal_context) => Padding(
    padding: const EdgeInsets.all(Spacing.LG),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  format_text(title),
                  style: Theme.of(modal_context).textTheme.titleMedium,
                ),
              ),
            ),
            AppIconButton(
              'close',
              label: 'Close',
              on_press: () => Navigator.of(modal_context).pop(),
            ),
          ],
        ),
        const SizedBox(height: Spacing.MD),
        Flexible(child: SingleChildScrollView(child: builder(modal_context))),
      ],
    ),
  );
  if (MediaQuery.of(context).size.width < Sizes.PHONE_BREAKPOINT) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (modal_context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modal_context).viewInsets.bottom,
        ),
        child: content(modal_context),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (modal_context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Sizes.FORM_WIDTH),
        child: content(modal_context),
      ),
    ),
  );
}

Future<bool> show_confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action_label,
  bool is_danger = false,
}) async {
  final result = await show_app_modal<bool>(
    context,
    title: title,
    builder: (modal_context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(format_text(message)),
        const SizedBox(height: Spacing.LG),
        JustifyRow(
          justify: RowJustify.between,
          children: [
            AppButton(
              'Keep as Is',
              short_label: 'Keep',
              tone: ButtonTone.secondary,
              on_press: () async => Navigator.of(modal_context).pop(false),
            ),
            AppButton(
              action_label,
              short_label: action_label.split(' ').first,
              tone: is_danger ? ButtonTone.danger : ButtonTone.primary,
              on_press: () async => Navigator.of(modal_context).pop(true),
            ),
          ],
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<void> show_text_modal(
  BuildContext context,
  String title,
  List<String> lines,
) => show_app_modal<void>(
  context,
  title: title,
  builder: (_) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final line in lines)
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.SM),
          child: Text(line),
        ),
    ],
  ),
);

Future<void> show_password_help(BuildContext context) =>
    show_text_modal(context, 'Password Help', const [
      'At Least 10 Characters',
      'At Least One Letter',
      'At Least One Number',
    ]);
