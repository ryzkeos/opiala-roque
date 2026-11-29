import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_dialogs.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../components/common/toast.dart';
import '../../resources/record_config.dart';
import '../../state/app_scope.dart';
import '../auth/password_page.dart';
import '../../components/common/justify_row.dart';

Future<void> confirm_logout(BuildContext context) async {
  final session = AppScope.of(context);
  final waiting = session.sync.pending_count;
  final is_confirmed = await show_confirm(
    context,
    title: 'Log Out',
    message: waiting == 0
        ? 'Do you want to log out'
        : '$waiting records are not sent yet. They stay on this device until you log in again',
    action_label: 'Log Out',
  );
  if (is_confirmed) await session.logout();
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final user = session.user ?? const <String, Object?>{};
    return DetailScaffold(
      title: 'Profile',
      children: [
        DetailList(ACCOUNTS.details(user)),
        JustifyRow(
          justify: RowJustify.between,
          children: [
            AppButton(
              'Edit Details',
              short_label: 'Edit',
              icon: 'edit',
              on_press: () async {
                final is_saved = await show_form_modal(
                  context,
                  title: 'Edit Details',
                  specs: PROFILE_FIELDS,
                  initial: user,
                  submit_label: 'Save Changes',
                  on_submit: (values) async {
                    await session.api.put('/api/me', values);
                    await session.reload_user();
                  },
                );
                if (is_saved && context.mounted) {
                  show_toast(context, 'Profile saved');
                }
              },
            ),
            AppButton(
              'Change Password',
              short_label: 'Password',
              tone: ButtonTone.secondary,
              on_press: () async {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PasswordPage()),
                );
              },
            ),
            AppButton(
              'Log Out',
              icon: 'logout',
              tone: ButtonTone.secondary,
              on_press: () => confirm_logout(context),
            ),
          ],
        ),
      ],
    );
  }
}
