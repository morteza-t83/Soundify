import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/services/account_service.dart';
import '../../l10n/app_localizations.dart';
import '../validation/sign_in_email.dart';
import '../view_models/password_recovery_view_model.dart';

class PasswordRecoveryPage extends StatefulWidget {
  const PasswordRecoveryPage({super.key, required this.onReturnToSignIn});

  final VoidCallback onReturnToSignIn;

  @override
  State<PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends State<PasswordRecoveryPage> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;

  Future<void> _verify() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final verified = await context.read<PasswordRecoveryViewModel>().reset(
      _code.text,
      _password.text,
    );
    if (mounted && verified) {
      _code.clear();
      _password.clear();
    }
  }

  Future<void> _resend() async {
    final viewModel = context.read<PasswordRecoveryViewModel>();
    await viewModel.resend();
    if (mounted && viewModel.failure == null) _code.clear();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final viewModel = context.watch<PasswordRecoveryViewModel>();
    final error = viewModel.failureCode == 'user_not_found'
        ? strings.recoveryAccountNotFound
        : viewModel.failureCode == 'weak_password'
        ? strings.passwordTooShort
        : switch (viewModel.failure) {
            VerificationFailure.invalidCode => strings.invalidVerificationCode,
            VerificationFailure.freshCodeRequired => strings.freshCodeRequired,
            VerificationFailure.rateLimited => strings.codeRateLimited,
            VerificationFailure.connection => strings.signInConnectionError,
            VerificationFailure.failed => strings.verificationError,
            null => null,
          };
    return Scaffold(
      appBar: AppBar(title: Text(strings.resetPassword)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (viewModel.isVerified) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(strings.passwordResetSuccess),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: widget.onReturnToSignIn,
                  child: Text(strings.signIn),
                ),
              ] else if (!viewModel.codeRequested) ...[
                TextFormField(
                  controller: _email,
                  enabled: !viewModel.isSubmitting,
                  decoration: InputDecoration(labelText: strings.email),
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  validator: (value) => isValidSignInEmail((value ?? '').trim())
                      ? null
                      : strings.invalidEmail,
                ),
                if (error != null)
                  Semantics(liveRegion: true, child: Text(error)),
                FilledButton(
                  onPressed: viewModel.canResend
                      ? () async {
                          if (!_form.currentState!.validate()) return;
                          await viewModel.requestCode(_email.text.trim());
                        }
                      : null,
                  child: Text(
                    viewModel.resendSeconds > 0
                        ? strings.resendIn(viewModel.resendSeconds)
                        : strings.requestRecoveryCode,
                  ),
                ),
              ] else ...[
                Text(strings.recoveryInstructions),
                const SizedBox(height: 8),
                Text(viewModel.email, textDirection: TextDirection.ltr),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _code,
                  decoration: InputDecoration(
                    labelText: strings.verificationCode,
                  ),
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  enabled: !viewModel.isSubmitting && !viewModel.needsFreshCode,
                  onFieldSubmitted: (_) => _verify(),
                  validator: (value) =>
                      RegExp(r'^[0-9]{6}$').hasMatch(value ?? '')
                      ? null
                      : strings.sixDigitCodeRequired,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  enabled: !viewModel.isSubmitting && !viewModel.needsFreshCode,
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: strings.newPassword,
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? strings.showPassword
                          : strings.hidePassword,
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                    ),
                  ),
                  validator: (value) => (value ?? '').length >= 8
                      ? null
                      : strings.passwordTooShort,
                ),
                const SizedBox(height: 16),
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
                if (viewModel.needsFreshCode &&
                    viewModel.failure != VerificationFailure.freshCodeRequired)
                  Text(strings.freshCodeRequired),
                FilledButton(
                  onPressed: viewModel.isSubmitting || viewModel.needsFreshCode
                      ? null
                      : _verify,
                  child: Text(
                    viewModel.isSubmitting
                        ? strings.pleaseWait
                        : strings.resetPassword,
                  ),
                ),
                TextButton(
                  onPressed: viewModel.canResend ? _resend : null,
                  child: Text(
                    viewModel.resendSeconds > 0
                        ? strings.resendIn(viewModel.resendSeconds)
                        : strings.resendCode,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
