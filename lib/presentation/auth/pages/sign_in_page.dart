import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/stores/session_store.dart';
import '../../../core/models/device_security_status.dart';
import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';
import '../dialogs/device_security_warning_dialog.dart';
import '../validation/sign_in_email.dart';
import '../view_models/sign_in_view_model.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({
    super.key,
    required this.onSignedIn,
    required this.onRegister,
    required this.onRecoverPassword,
    required this.onVerificationRequired,
  });

  final VoidCallback onSignedIn;
  final VoidCallback onRegister;
  final VoidCallback onRecoverPassword;
  final ValueChanged<String> onVerificationRequired;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<SignInViewModel>().canRetryBiometrics) {
        _unlock();
      }
    });
  }

  Future<void> _unlock() async {
    final success = await context.read<SignInViewModel>().unlockWithBiometrics(
      AppLocalizations.of(context)!.biometricReason,
      _confirmDeviceWarning,
    );
    if (mounted && ModalRoute.of(context)?.isCurrent == true && success) {
      widget.onSignedIn();
    }
  }

  Future<bool> _confirmDeviceWarning(DeviceSecurityStatus status) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    final proceed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeviceSecurityWarningDialog(status: status),
    );
    return mounted && proceed == true;
  }

  Future<void> _submit() async {
    final viewModel = context.read<SignInViewModel>();
    if (viewModel.isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      viewModel.clearFailure();
      return;
    }
    FocusScope.of(context).unfocus();

    final signedIn = await viewModel.signIn(
      email: _email.text,
      password: _password.text,
      confirmDeviceWarning: _confirmDeviceWarning,
    );
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (!signedIn) {
      if (viewModel.verificationEmail case final email?) {
        _password.clear();
        widget.onVerificationRequired(email);
      }
      return;
    }
    _password.clear();
    widget.onSignedIn();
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
    final viewModel = context.watch<SignInViewModel>();
    final isSubmitting = viewModel.isSubmitting;
    final errorMessage = switch (viewModel.failure) {
      PasswordSignInResult.invalidCredentials => strings.invalidCredentials,
      PasswordSignInResult.accountNotVerified => strings.accountNotVerified,
      PasswordSignInResult.accountDisabled => strings.accountDisabled,
      PasswordSignInResult.connectionFailed => strings.signInConnectionError,
      PasswordSignInResult.failed => strings.signInError,
      _ => null,
    };
    final deviceStatus = viewModel.deviceStatus;
    final deviceStatusMessage =
        deviceStatus == null || deviceStatus.hasDetectedRisk
        ? null
        : deviceStatus == DeviceSecurityStatus.unavailable
        ? strings.deviceSecurityUnavailable
        : strings.deviceNoIssuesDetected;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.signIn),
        actions: [LanguageSelector(enabled: !isSubmitting)],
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
                    enabled: !isSubmitting,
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
                        onPressed: isSubmitting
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
                    enabled: !isSubmitting,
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
                    onPressed: isSubmitting ? null : _submit,
                    child: Text(
                      isSubmitting ? strings.signingIn : strings.signIn,
                    ),
                  ),
                  if (viewModel.canRetryBiometrics)
                    TextButton.icon(
                      onPressed: isSubmitting ? null : _unlock,
                      icon: const Icon(Icons.fingerprint),
                      label: Text(strings.biometricRetry),
                    ),
                  if (viewModel.verificationEmail case final email?)
                    TextButton(
                      onPressed: isSubmitting
                          ? null
                          : () => widget.onVerificationRequired(email),
                      child: Text(strings.verifyEmail),
                    ),
                  TextButton(
                    onPressed: isSubmitting ? null : widget.onRegister,
                    child: Text(strings.register),
                  ),
                  TextButton(
                    onPressed: isSubmitting ? null : widget.onRecoverPassword,
                    child: Text(strings.forgotPassword),
                  ),
                  if (deviceStatusMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(deviceStatusMessage),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
