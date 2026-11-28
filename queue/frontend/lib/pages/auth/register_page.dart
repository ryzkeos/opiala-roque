import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_dialogs.dart';
import '../../components/common/async_view.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../state/app_scope.dart';
import '../../components/common/justify_row.dart';

const CONFIRM_PASSWORD_FIELD = FieldSpec(
  'confirm_password',
  'Confirm Password',
  kind: FieldKind.password,
  required: true,
  max_length: 128,
);

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  Future<void> _register(
    BuildContext context,
    Map<String, Object?> values,
  ) async {
    if (values['password'] != values['confirm_password']) {
      throw ValidationError({'confirm_password': 'The passwords do not match'});
    }
    await AppScope.of(context).api
        .post('/api/auth/register', {...values}..remove('confirm_password'));
    if (!context.mounted) return;
    await show_text_modal(context, 'Request Sent', const [
      'Wait for the shop to approve your account before you log in.',
    ]);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: 'Create Account',
    children: [
      AsyncView(
        load: () => AppScope.of(context).api.get('/api/public/config'),
        builder: (context, config, _) => DynamicForm(
          specs: const [
            ...CREDENTIAL_FIELDS,
            CONFIRM_PASSWORD_FIELD,
            ...PROFILE_FIELDS,
          ],
          footer: [
            JustifyRow(
              justify: RowJustify.between,
              children: [
                AppButton(
                  'Read Privacy Notice',
                  tone: ButtonTone.text,
                  on_press: () => show_text_modal(context, 'Privacy Notice', [
                    '${config['privacy_notice']}',
                  ]),
                ),
              ],
            ),
          ],
          consent_label: 'I Accept the Privacy Notice',
          submit_label: 'Send Request',
          on_submit: (values) => _register(context, values),
        ),
      ),
    ],
  );
}
