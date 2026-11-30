import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/dynamic_form.dart';
import '../../state/app_scope.dart';
import 'login_page.dart';
import 'register_page.dart';

class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) => AuthFrame(
    title: 'Set Up the Admin',
    subtitle: 'This is done once on this phone',
    children: [
      DynamicForm(
        specs: const [
          ...CREDENTIAL_FIELDS,
          CONFIRM_PASSWORD_FIELD,
          ...PROFILE_FIELDS,
        ],
        submit_label: 'Create Admin',
        on_submit: (values) async {
          if (values['password'] != values['confirm_password']) {
            throw ValidationError({
              'confirm_password': 'The passwords do not match',
            });
          }
          await AppScope.of(context)
              .set_up_admin({...values}..remove('confirm_password'));
        },
      ),
    ],
  );
}
