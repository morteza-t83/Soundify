import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/stores/session_store.dart';
import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.onSignedIn});

  final VoidCallback onSignedIn;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  static const _emailAtom = r"[a-zA-Z0-9!#$%&'*+/=?^_`{|}~-]+";
  static const _domainLabel =
      r'[\p{L}\p{N}](?:[\p{L}\p{N}-]{0,61}[\p{L}\p{N}])?';
  static final _emailPattern = RegExp(
    '^$_emailAtom(?:\\.$_emailAtom)*@$_domainLabel(?:\\.$_domainLabel)+\$',
    unicode: true,
  );
  static final _persianInput = RegExp(
    r'\p{Script_Extensions=Arabic}',
    unicode: true,
  );

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _emailInputFormatter = _credentialInputFormatter();
  late final _passwordInputFormatter = _credentialInputFormatter();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  PasswordSignInResult? _failure;

  TextInputFormatter _credentialInputFormatter() {
    var lastCommittedValue = TextEditingValue.empty;
    return TextInputFormatter.withFunction((previous, next) {
      if (previous.composing.isCollapsed &&
          !_persianInput.hasMatch(previous.text)) {
        lastCommittedValue = previous;
      }
      if (!next.composing.isCollapsed || !_persianInput.hasMatch(next.text)) {
        return next;
      }
      final strings = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(strings.persianInputNotAllowed)));
      return lastCommittedValue;
    });
  }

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
                    textAlign: TextAlign.left,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    inputFormatters: [_emailInputFormatter],
                    enabled: !_isSubmitting,
                    validator: (value) {
                      final email = value ?? '';
                      if (_persianInput.hasMatch(email)) {
                        return strings.persianInputNotAllowed;
                      }
                      return _emailPattern.hasMatch(email)
                          ? null
                          : strings.invalidEmail;
                    },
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
                    textAlign: TextAlign.left,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    enableSuggestions: false,
                    inputFormatters: [_passwordInputFormatter],
                    enabled: !_isSubmitting,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) {
                      final password = value ?? '';
                      if (_persianInput.hasMatch(password)) {
                        return strings.persianInputNotAllowed;
                      }
                      return password.isEmpty ? strings.passwordRequired : null;
                    },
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
