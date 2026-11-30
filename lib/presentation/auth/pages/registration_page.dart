import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/services/account_service.dart';
import '../../../core/errors/request_failure.dart';
import '../../l10n/app_localizations.dart';
import '../validation/sign_in_email.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key, required this.onRegistered});

  final void Function(String email, Duration resendDelay) onRegistered;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  RegistrationFailure? _failure;

  Future<void> _submit() async {
    if (_isSubmitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });
    final email = _email.text.trim();
    try {
      final delay = await context.read<AccountService>().register(
        username: _username.text.trim(),
        email: email,
        password: _password.text,
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      _password.clear();
      widget.onRegistered(email, delay);
    } on RequestFailure catch (failure) {
      if (mounted) {
        setState(() => _failure = AccountService.registrationFailure(failure));
      }
    } on Exception {
      if (mounted) {
        setState(() => _failure = RegistrationFailure.failed);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final error = switch (_failure) {
      RegistrationFailure.emailAlreadyExists => strings.emailAlreadyExists,
      RegistrationFailure.usernameAlreadyExists =>
        strings.usernameAlreadyExists,
      RegistrationFailure.invalidEmail => strings.invalidEmail,
      RegistrationFailure.weakPassword => strings.passwordTooShort,
      RegistrationFailure.connection => strings.signInConnectionError,
      null => null,
      RegistrationFailure.failed => strings.registrationError,
    };
    return Scaffold(
      appBar: AppBar(title: Text(strings.register)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _username,
                decoration: InputDecoration(labelText: strings.username),
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? strings.usernameRequired
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                decoration: InputDecoration(labelText: strings.email),
                enabled: !_isSubmitting,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                validator: (value) => isValidSignInEmail((value ?? '').trim())
                    ? null
                    : strings.invalidEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: strings.password,
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? strings.showPassword
                        : strings.hidePassword,
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                  ),
                ),
                enabled: !_isSubmitting,
                obscureText: _obscurePassword,
                textDirection: TextDirection.ltr,
                autocorrect: false,
                enableSuggestions: false,
                onFieldSubmitted: (_) => _submit(),
                validator: (value) => (value ?? '').runes.length < 8
                    ? strings.passwordTooShort
                    : null,
              ),
              const SizedBox(height: 24),
              if (error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(
                  _isSubmitting ? strings.registering : strings.register,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
