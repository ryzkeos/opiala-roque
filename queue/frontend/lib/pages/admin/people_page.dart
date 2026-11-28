import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../auth/register_page.dart';
import '../../components/common/justify_row.dart';

class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key});

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  final _signal = ReloadSignal();
  String _role = 'payer';

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final role = Role.values.byName(_role);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (page_context) => DetailScaffold(
          title: 'Add ${label_of(role.name)}',
          children: [
            DynamicForm(
              specs: [
                const FieldSpec(
                  'username',
                  'Username',
                  kind: FieldKind.username,
                  required: true,
                  max_length: 30,
                ),
                const FieldSpec(
                  'password',
                  'Temporary Password',
                  kind: FieldKind.password,
                  required: true,
                  max_length: 128,
                ),
                CONFIRM_PASSWORD_FIELD,
                ...PROFILE_FIELDS,
                if (role != Role.payer) ...STAFF_FIELDS,
              ],
              initial: const {'preferred_contact': 'call'},
              consent_label: role == Role.payer
                  ? 'The Buyer Accepted the Privacy Notice'
                  : null,
              submit_label: 'Create Account',
              on_submit: (values) async {
                if (values['password'] != values['confirm_password']) {
                  throw ValidationError({
                    'confirm_password': 'The passwords do not match',
                  });
                }
                await AppScope.of(page_context).api.post(
                  '/api/users',
                  {...values, 'role': role.name}..remove('confirm_password'),
                );
                if (page_context.mounted) Navigator.of(page_context).pop();
              },
            ),
          ],
        ),
      ),
    );
    _signal.reload();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentBar(
        options: const {
          'payer': 'Buyers',
          'collector': 'Collectors',
          'admin': 'Admins',
        },
        selected: _role,
        on_select: (value) => setState(() => _role = value),
      ),
      const SizedBox(height: Spacing.SM),
      JustifyRow(
        justify: RowJustify.between,
        children: [AppButton('Add Account', icon: 'plus', on_press: _add)],
      ),
      const SizedBox(height: Spacing.MD),
      RecordList(
        ACCOUNTS,
        key: ValueKey(_role),
        signal: _signal,
        query: {'role': _role},
      ),
    ],
  );
}
