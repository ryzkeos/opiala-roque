import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_text_field.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/toast.dart';
import '../../services/api_client.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import 'register_page.dart';
import '../../components/common/justify_row.dart';

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Spacing.XL),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Sizes.FORM_WIDTH),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    format_text(subtitle),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: Spacing.XL),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _log_in() async {
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your username and password');
      return;
    }
    setState(() => _error = null);
    try {
      await AppScope.of(context).login(_username.text.trim(), _password.text);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _change_server() async {
    final session = AppScope.of(context);
    final is_saved = await show_form_modal(
      context,
      title: 'Server Address',
      specs: const [
        FieldSpec('url', 'Server Address', required: true, max_length: 200),
      ],
      initial: {'url': session.api.base_url},
      submit_label: 'Save Address',
      on_submit: (values) async {
        final url = values['url'] as String;
        final parsed = Uri.tryParse(url);
        if (parsed == null ||
            !const ['http', 'https'].contains(parsed.scheme) ||
            parsed.host.isEmpty) {
          throw ValidationError({
            'url': 'Start with https:// and add the host',
          });
        }
        await session.set_server_url(url);
      },
    );
    if (is_saved && mounted) show_toast(context, 'Server address saved');
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
    title: AppScope.of(context).shop_name,
    subtitle: 'Log in to continue',
    children: [
      AppTextField(
        label: 'Username',
        controller: _username,
        kind: FieldKind.username,
      ),
      AppTextField(
        label: 'Password',
        controller: _password,
        kind: FieldKind.password,
        error: _error,
        on_submit: _log_in,
      ),
      JustifyRow(
        justify: RowJustify.between,
        children: [AppButton('Log In', on_press: _log_in)],
      ),
      const SizedBox(height: Spacing.SM),
      JustifyRow(
        justify: RowJustify.between,
        children: [
          AppButton(
            'Create Buyer Account',
            tone: ButtonTone.secondary,
            on_press: () async {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RegisterPage()),
              );
            },
          ),
        ],
      ),
      JustifyRow(
        justify: RowJustify.between,
        children: [
          AppButton(
            'Server Address',
            tone: ButtonTone.text,
            on_press: _change_server,
          ),
        ],
      ),
    ],
  );
}
