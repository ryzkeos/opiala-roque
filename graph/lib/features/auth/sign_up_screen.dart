import 'package:flutter/material.dart';

import '../../core/errors/app_exception.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/fit_row.dart';
import 'auth_widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _mobile = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  static final RegExp _email_pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _check() {
    if (_name.text.trim().isEmpty) return 'Enter your full name.';
    if (!_email_pattern.hasMatch(_email.text.trim())) {
      return 'Enter a valid email address.';
    }
    final digits = _mobile.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10) return 'Enter a valid mobile number.';
    if (_password.text.length < 8) {
      return 'Use a password with at least 8 characters.';
    }
    return null;
  }

  Future<void> _sign_up() async {
    final problem = _check();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.sign_up(
        full_name: _name.text,
        email: _email.text,
        mobile: _mobile.text,
        password: _password.text,
      );
      navigator.popUntil((route) => route.isFirst);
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
    return Scaffold(
      appBar: AppBar(),
      body: AuthFrame(
        title: 'Create Account',
        subtitle: 'The same account works in Peso Collector',
        children: [
          const FieldLabel('Full Name'),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Juan Dela Cruz'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Email'),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(hintText: 'you@email.com'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Mobile'),
          TextField(
            controller: _mobile,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(hintText: '09171234567'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Password'),
          TextField(
            controller: _password,
            obscureText: _hide,
            onSubmitted: (_) => _sign_up(),
            decoration: InputDecoration(
              hintText: 'At least 8 characters',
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
                label: 'Sign Up',
                icon: Icons.person_add_alt_1_rounded,
                on_pressed: _busy ? null : _sign_up,
                busy: _busy,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
