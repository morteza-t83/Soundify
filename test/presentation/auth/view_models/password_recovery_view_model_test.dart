import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/account_service.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/presentation/auth/view_models/password_recovery_view_model.dart';

import '../../../data/auth/repositories/account_repository_fake.dart';

void main() {
  test(
    'request then reset uses the email and new password without signing in',
    () async {
      final repository = AccountRepositoryFake()..delay = Duration.zero;
      final model = PasswordRecoveryViewModel(AccountService(repository));
      addTearDown(model.dispose);
      expect(await model.reset('012345', 'new-password'), isFalse);
      await model.requestCode('listener@example.com');
      expect(model.codeRequested, isTrue);
      expect(await model.reset('012345', 'new-password'), isTrue);
      expect(repository.verifiedEmail, 'listener@example.com');
      expect(repository.verifiedCode, '012345');
      expect(repository.registeredPassword, 'new-password');
      expect(model.isVerified, isTrue);
    },
  );

  for (final delay in [null, const Duration(seconds: 12)]) {
    test('request and rate limit respect countdown $delay', () {
      fakeAsync((time) {
        final repository = AccountRepositoryFake()..delay = delay;
        final model = PasswordRecoveryViewModel(
          AccountService(repository),
          now: time.getClock(DateTime(2026)).now,
        );
        model.requestCode('listener@example.com');
        time.flushMicrotasks();
        expect(model.resendSeconds, delay?.inSeconds ?? 60);
        model.resend();
        time.flushMicrotasks();
        expect(repository.resendCalls, 1);
        time.elapse(delay ?? const Duration(seconds: 60));
        repository.failure = RequestFailure(
          kind: RequestFailureKind.response,
          statusCode: 429,
          retryAfter: delay,
        );
        model.resend();
        time.flushMicrotasks();
        expect(model.resendSeconds, delay?.inSeconds ?? 60);
        expect(model.failure, VerificationFailure.rateLimited);
        model.dispose();
      });
    });
  }

  for (final code in ['otp_expired', 'otp_attempts_exceeded']) {
    test('$code requires a fresh recovery code', () async {
      final repository = AccountRepositoryFake()..delay = Duration.zero;
      final model = PasswordRecoveryViewModel(AccountService(repository));
      addTearDown(model.dispose);
      await model.requestCode('listener@example.com');
      repository.failure = RequestFailure(
        kind: RequestFailureKind.response,
        code: code,
      );
      expect(await model.reset('123456', 'new-password'), isFalse);
      expect(model.needsFreshCode, isTrue);
      repository.failure = null;
      expect(await model.reset('123456', 'new-password'), isFalse);
      await model.resend();
      expect(model.needsFreshCode, isFalse);
      expect(await model.reset('123456', 'new-password'), isTrue);
    });
  }

  test('disposed flow ignores a late code request', () async {
    final pending = Completer<Duration?>();
    final repository = AccountRepositoryFake()..pendingResend = pending.future;
    final model = PasswordRecoveryViewModel(AccountService(repository));
    final operation = model.requestCode('listener@example.com');
    model.dispose();
    pending.complete(const Duration(seconds: 60));
    await operation;
    expect(model.codeRequested, isFalse);
    expect(model.resendSeconds, 0);
  });
}
