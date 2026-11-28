import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../components/common/toast.dart';
import '../../state/app_scope.dart';
import 'login_page.dart';
import 'register_page.dart';
import '../../components/common/justify_row.dart';

class PasswordPage extends StatelessWidget {
  const PasswordPage({super.key, this.is_forced = false});
  final bool is_forced;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final form = DynamicForm(
      specs: const [
        FieldSpec(
          'current_password',
          'Current Password',
          kind: FieldKind.secret,
          required: true,
          max_length: 128,
        ),
        FieldSpec(
          'new_password',
          'New Password',
          kind: FieldKind.password,
          required: true,
          max_length: 128,
        ),
        CONFIRM_PASSWORD_FIELD,
      ],
      submit_label: 'Change Password',
      on_submit: (values) async {
        if (values['new_password'] != values['confirm_password']) {
          throw ValidationError({
            'confirm_password': 'The passwords do not match',
          });
        }
        await session.api.post('/api/auth/password', values);
        await session.reload_user();
        if (!context.mounted) return;
        show_toast(context, 'Password changed');
        if (!is_forced) Navigator.of(context).pop();
      },
    );
    if (!is_forced) {
      return DetailScaffold(title: 'Change Password', children: [form]);
    }
    return AuthFrame(
      title: 'Set a New Password',
      subtitle: 'Replace your temporary password to continue',
      children: [
        form,
        JustifyRow(
          justify: RowJustify.between,
          children: [
            AppButton(
              'Log Out',
              tone: ButtonTone.text,
              on_press: session.logout,
            ),
          ],
        ),
      ],
    );
  }
}
