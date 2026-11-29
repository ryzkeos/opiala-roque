import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/app_text_field.dart';
import '../../components/common/dynamic_form.dart';
import '../../services/local_api.dart';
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
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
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
      JustifyRow(children: [AppButton('Log In', on_press: _log_in)]),
      const SizedBox(height: Spacing.SM),
      JustifyRow(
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
    ],
  );
}
