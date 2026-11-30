import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/services/account_service.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/email_verification_view_model.dart';

class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({super.key, required this.onReturnToSignIn});

  final VoidCallback onReturnToSignIn;

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();

  Future<void> _verify() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final verified = await context.read<EmailVerificationViewModel>().verify(
      _code.text,
    );
    if (mounted && verified) _code.clear();
  }

  Future<void> _resend() async {
    final viewModel = context.read<EmailVerificationViewModel>();
    await viewModel.resend();
    if (mounted && viewModel.failure == null) _code.clear();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final viewModel = context.watch<EmailVerificationViewModel>();
    final error = switch (viewModel.failure) {
      VerificationFailure.invalidCode => strings.invalidVerificationCode,
      VerificationFailure.freshCodeRequired => strings.freshCodeRequired,
      VerificationFailure.rateLimited => strings.codeRateLimited,
      VerificationFailure.connection => strings.signInConnectionError,
      VerificationFailure.failed => strings.verificationError,
      null => null,
    };
    return Scaffold(
      appBar: AppBar(title: Text(strings.verifyEmail)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (viewModel.isVerified) ...[
                Semantics(liveRegion: true, child: Text(strings.emailVerified)),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: widget.onReturnToSignIn,
                  child: Text(strings.signIn),
                ),
              ] else ...[
                Text(strings.verificationInstructions),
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
                        : strings.verifyEmail,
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
