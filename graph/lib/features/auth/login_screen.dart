import 'package:flutter/material.dart';

import '../../core/errors/app_exception.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import 'auth_widgets.dart';
import 'sign_up_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _log_in() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.sign_in(_email.text, _password.text);
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Peso Collector could not be reached.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: AuthFrame(
        title: 'Peso Graph',
        subtitle: 'Use your Peso Collector account to find the nearest seller',
        children: [
          const FieldLabel('Email'),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(hintText: 'you@email.com'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Password'),
          TextField(
            controller: _password,
            obscureText: _hide,
            onSubmitted: (_) => _log_in(),
            decoration: InputDecoration(
              hintText: 'Enter your password',
              suffixIcon: IconButton(
                onPressed: () => setState(() => _hide = !_hide),
                icon: Icon(
                  _hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          ErrorLine(_error),
          const SizedBox(height: 12),
          FitRow(
            actions: [
              FitAction(
                label: 'Log In',
                icon: Icons.login_rounded,
                on_pressed: _busy ? null : _log_in,
                busy: _busy,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: LabelText(
                  'No Account Yet?',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SignUpScreen()),
                ),
                child: const LabelText('Sign Up'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
