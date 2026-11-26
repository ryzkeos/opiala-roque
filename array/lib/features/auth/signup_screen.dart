import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'role_select_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final GlobalKey<FormState> _form_key = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _mobile = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String? _email_rule(String? value) {
    if (value == null || !value.contains('@') || !value.contains('.')) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _password_rule(String? value) {
    if (value == null || value.length < 8) return 'At least 8 characters';
    return null;
  }

  String? _confirm_rule(String? value) {
    if (value != _password.text) return 'Passwords do not match';
    return null;
  }

  void _submit() {
    if (!_form_key.currentState!.validate()) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.page_padding,
            0,
            AppTheme.page_padding,
            24,
          ),
          child: Form(
            key: _form_key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Create account', style: text.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  'Join the community of peso collectors',
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                _field('Full name', _name, 'Juan Dela Cruz', _required),
                _field(
                  'Email',
                  _email,
                  'you@email.com',
                  _email_rule,
                  type: TextInputType.emailAddress,
                ),
                _field(
                  'Mobile number',
                  _mobile,
                  '09XX XXX XXXX',
                  _required,
                  type: TextInputType.phone,
                ),
                _field(
                  'Password',
                  _password,
                  'At least 8 characters',
                  _password_rule,
                  obscure: true,
                ),
                _field(
                  'Confirm password',
                  _confirm,
                  'Repeat your password',
                  _confirm_rule,
                  obscure: true,
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Sign up'),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account?',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Log in'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String hint,
    FormFieldValidator<String> validator, {
    bool obscure = false,
    TextInputType? type,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextFormField(
            controller: controller,
            obscureText: obscure,
            keyboardType: type,
            validator: validator,
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}
