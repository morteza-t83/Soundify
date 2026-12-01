import 'package:flutter/foundation.dart';

import '../../../application/auth/services/account_service.dart';
import '../../../core/errors/request_failure.dart';
import 'resend_countdown.dart';

class EmailVerificationViewModel extends ChangeNotifier {
  EmailVerificationViewModel(
    this._accountService, {
    required this.email,
    Duration initialResendDelay = Duration.zero,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _startCountdown(
      initialResendDelay > Duration.zero
          ? initialResendDelay
          : _accountService.remainingVerificationResendDelay(email, _now()),
    );
  }

  final AccountService _accountService;
  final String email;
  final DateTime Function() _now;
  late final _countdown = ResendCountdown(_now, notifyListeners);
  bool _disposed = false;
  bool _isSubmitting = false;
  bool _isVerified = false;
  bool _needsFreshCode = false;
  VerificationFailure? _failure;

  int get resendSeconds => _countdown.seconds;
  bool get isSubmitting => _isSubmitting;
  bool get isVerified => _isVerified;
  bool get needsFreshCode => _needsFreshCode;
  VerificationFailure? get failure => _failure;
  bool get canResend =>
      !_disposed && !_isSubmitting && !_isVerified && _countdown.seconds == 0;

  Future<bool> verify(String code) async {
    if (_disposed || _isSubmitting || _isVerified || _needsFreshCode) {
      return false;
    }
    _isSubmitting = true;
    _failure = null;
    notifyListeners();
    try {
      await _accountService.verifyEmail(email: email, code: code);
      if (_disposed) return false;
      _isVerified = true;
      _countdown.cancel();
      return true;
    } on RequestFailure catch (failure) {
      if (!_disposed) _recordFailure(failure);
      return false;
    } on Exception {
      if (!_disposed) _failure = VerificationFailure.failed;
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  Future<void> resend() async {
    if (!canResend) return;
    _isSubmitting = true;
    _failure = null;
    notifyListeners();
    try {
      final delay = await _accountService.requestVerificationCode(email);
      if (_disposed) return;
      _needsFreshCode = false;
      _startCountdown(delay);
    } on RequestFailure catch (failure) {
      if (_disposed) return;
      _recordFailure(failure);
    } on Exception {
      if (_disposed) return;
      _failure = VerificationFailure.failed;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  void _recordFailure(RequestFailure failure) {
    _failure = AccountService.verificationFailure(failure);
    if (_failure == VerificationFailure.rateLimited) {
      _startCountdown(AccountService.resendDelay(failure.retryAfter));
    }
    if (_failure == VerificationFailure.freshCodeRequired) {
      _needsFreshCode = true;
    }
  }

  void _startCountdown(Duration delay) {
    final deadline = _countdown.start(delay);
    _accountService.deferVerificationResend(email, deadline);
  }

  @override
  void dispose() {
    _disposed = true;
    _countdown.cancel();
    super.dispose();
  }
}
