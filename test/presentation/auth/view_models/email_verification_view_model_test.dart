import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/account_service.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/presentation/auth/view_models/email_verification_view_model.dart';

import '../../../data/auth/repositories/account_repository_fake.dart';

void main() {
  test(
    'reopening verification preserves the remaining per-email resend wait',
    () {
      fakeAsync((time) {
        final repository = AccountRepositoryFake();
        final service = AccountService(repository);
        final clock = time.getClock(DateTime(2026)).now;
        final first = EmailVerificationViewModel(
          service,
          email: 'listener@example.com',
          now: clock,
        );
        first.resend();
        time.flushMicrotasks();
        time.elapse(const Duration(seconds: 23));
        first.dispose();
        final reopened = EmailVerificationViewModel(
          service,
          email: 'listener@example.com',
          now: clock,
        );
        expect(reopened.resendSeconds, 37);
        expect(reopened.canResend, isFalse);
        expect(repository.resendCalls, 1);
        reopened.dispose();
      });
    },
  );

  for (final operation in ['verify', 'resend']) {
    test('disposal ignores a late $operation response', () async {
      final repository = AccountRepositoryFake();
      final verification = Completer<void>();
      final resend = Completer<Duration?>();
      repository.pendingVerification = verification.future;
      repository.pendingResend = resend.future;
      final viewModel = EmailVerificationViewModel(
        AccountService(repository),
        email: 'listener@example.com',
      );
      var notifications = 0;
      viewModel.addListener(() => notifications++);
      final pending = operation == 'verify'
          ? viewModel.verify('123456')
          : viewModel.resend();
      viewModel.dispose();
      final before = notifications;
      verification.complete();
      resend.complete(const Duration(seconds: 60));
      await pending;
      expect(viewModel.isVerified, isFalse);
      expect(viewModel.resendSeconds, 0);
      expect(notifications, before);
    });
  }

  test('network failure preserves the current code flow for retry', () async {
    final repository = AccountRepositoryFake()
      ..failure = const RequestFailure(kind: RequestFailureKind.connection);
    final viewModel = EmailVerificationViewModel(
      AccountService(repository),
      email: 'listener@example.com',
    );
    addTearDown(viewModel.dispose);
    expect(await viewModel.verify('123456'), isFalse);
    expect(viewModel.failure, VerificationFailure.connection);
    expect(viewModel.needsFreshCode, isFalse);
    expect(viewModel.isSubmitting, isFalse);
    repository.failure = null;
    expect(await viewModel.verify('123456'), isTrue);
  });

  test('a 429 from verification also restarts the resend wait', () {
    fakeAsync((time) {
      final repository = AccountRepositoryFake()
        ..failure = const RequestFailure(
          kind: RequestFailureKind.response,
          statusCode: 429,
          retryAfter: Duration(seconds: 9),
        );
      final viewModel = EmailVerificationViewModel(
        AccountService(repository),
        email: 'listener@example.com',
        now: time.getClock(DateTime(2026)).now,
      );
      viewModel.verify('123456');
      time.flushMicrotasks();
      expect(viewModel.resendSeconds, 9);
      expect(viewModel.failure, VerificationFailure.rateLimited);
      viewModel.dispose();
    });
  });

  for (final code in ['otp_expired', 'otp_attempts_exceeded', 'invalid_otp']) {
    test(
      '$code keeps the user in verification with appropriate recovery',
      () async {
        final repository = AccountRepositoryFake()
          ..failure = RequestFailure(
            kind: RequestFailureKind.response,
            statusCode: 400,
            code: code,
          );
        final viewModel = EmailVerificationViewModel(
          AccountService(repository),
          email: 'listener@example.com',
        );
        addTearDown(viewModel.dispose);
        expect(await viewModel.verify('123456'), isFalse);
        expect(viewModel.isVerified, isFalse);
        expect(viewModel.needsFreshCode, code != 'invalid_otp');
        expect(
          viewModel.failure,
          code == 'invalid_otp'
              ? VerificationFailure.invalidCode
              : VerificationFailure.freshCodeRequired,
        );
        expect(viewModel.canResend, isTrue);
        repository.failure = null;
        await viewModel.resend();
        expect(viewModel.needsFreshCode, isFalse);
        expect(await viewModel.verify('654321'), isTrue);
      },
    );
  }

  test('a valid code verifies without signing in', () async {
    final repository = AccountRepositoryFake();
    final viewModel = EmailVerificationViewModel(
      AccountService(repository),
      email: 'listener@example.com',
    );
    addTearDown(viewModel.dispose);
    expect(await viewModel.verify('012345'), isTrue);
    expect(viewModel.isVerified, isTrue);
    expect(repository.verifiedEmail, 'listener@example.com');
    expect(repository.verifiedCode, '012345');
    expect(viewModel.canResend, isFalse);
  });

  for (final wait in <Duration?>[null, const Duration(seconds: 17)]) {
    test('resend honors success and rate-limit waits: $wait', () {
      fakeAsync((time) {
        final repository = AccountRepositoryFake()..delay = wait;
        final viewModel = EmailVerificationViewModel(
          AccountService(repository),
          email: 'listener@example.com',
          now: time.getClock(DateTime(2026)).now,
        );
        viewModel.resend();
        viewModel.resend();
        time.flushMicrotasks();
        expect(repository.resendCalls, 1);
        expect(viewModel.resendSeconds, wait?.inSeconds ?? 60);
        viewModel.resend();
        expect(repository.resendCalls, 1);
        time.elapse(wait ?? const Duration(seconds: 60));

        repository.failure = RequestFailure(
          kind: RequestFailureKind.response,
          statusCode: 429,
          retryAfter: wait,
        );
        viewModel.resend();
        time.flushMicrotasks();
        expect(viewModel.resendSeconds, wait?.inSeconds ?? 60);
        expect(viewModel.failure, VerificationFailure.rateLimited);
        viewModel.dispose();
      });
    });
  }

  test(
    'opening verification does not send a code and registration wait expires',
    () {
      fakeAsync((time) {
        final repository = AccountRepositoryFake();
        final viewModel = EmailVerificationViewModel(
          AccountService(repository),
          email: 'listener@example.com',
          initialResendDelay: const Duration(seconds: 60),
          now: time.getClock(DateTime(2026)).now,
        );
        expect(repository.resendCalls, 0);
        expect(viewModel.resendSeconds, 60);
        expect(viewModel.canResend, isFalse);
        time.elapse(const Duration(seconds: 59));
        expect(viewModel.resendSeconds, 1);
        time.elapse(const Duration(seconds: 1));
        expect(viewModel.canResend, isTrue);
        viewModel.dispose();
        expect(time.periodicTimerCount, 0);

        final reopened = EmailVerificationViewModel(
          AccountService(repository),
          email: 'listener@example.com',
        );
        expect(reopened.canResend, isTrue);
        expect(repository.resendCalls, 0);
        reopened.dispose();
      });
    },
  );
}
