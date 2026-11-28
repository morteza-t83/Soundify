import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/stores/session_store.dart';
import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';
import '../validation/sign_in_email.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.onSignedIn});

  final VoidCallback onSignedIn;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  PasswordSignInResult? _failure;

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _failure = null);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final result = await context.read<SessionStore>().signIn(
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (result == PasswordSignInResult.signedIn) {
      _password.clear();
      widget.onSignedIn();
      return;
    }
    setState(() {
      _isSubmitting = false;
      _failure = result;
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final errorMessage = switch (_failure) {
      PasswordSignInResult.invalidCredentials => strings.invalidCredentials,
      PasswordSignInResult.accountNotVerified => strings.accountNotVerified,
      PasswordSignInResult.accountDisabled => strings.accountDisabled,
      PasswordSignInResult.connectionFailed => strings.signInConnectionError,
      PasswordSignInResult.failed => strings.signInError,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.signIn),
        actions: [LanguageSelector(enabled: !_isSubmitting)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(labelText: strings.email),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    enabled: !_isSubmitting,
                    validator: (value) => isValidSignInEmail(value ?? '')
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
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                      ),
                    ),
                    obscureText: _obscurePassword,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    enableSuggestions: false,
                    enabled: !_isSubmitting,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) =>
                        (value ?? '').isEmpty ? strings.passwordRequired : null,
                  ),
                  const SizedBox(height: 24),
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          errorMessage,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: Text(
                      _isSubmitting ? strings.signingIn : strings.signIn,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
