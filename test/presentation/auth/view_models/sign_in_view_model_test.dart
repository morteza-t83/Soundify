import 'package:soundify/core/models/user_profile.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/device_security_service.dart';
import 'package:soundify/application/auth/stores/session_store.dart';
import 'package:soundify/core/models/device_security_status.dart';
import 'package:soundify/core/models/token_pair.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/data/auth/adapters/device_security_checker.dart';
import 'package:soundify/data/auth/repositories/auth_repository.dart';
import 'package:soundify/data/auth/storage/secure_token_storage.dart';
import 'package:soundify/presentation/auth/view_models/sign_in_view_model.dart';

const _tokens = TokenPair(accessToken: 'access', refreshToken: 'refresh');

void main() {
  late _DeviceSecurityChecker checker;
  late _AuthRepository repository;
  late _TokenStorage storage;
  late SessionStore store;
  late SignInViewModel viewModel;

  setUp(() {
    checker = _DeviceSecurityChecker();
    repository = _AuthRepository();
    storage = _TokenStorage();
    final security = DeviceSecurityService(checker);
    store = SessionStore(repository, storage, security);
    viewModel = SignInViewModel(store, security);
    addTearDown(store.dispose);
  });

  test(
    'only account_not_verified exposes the email from that sign-in attempt',
    () async {
      repository.failure = const RequestFailure(
        kind: RequestFailureKind.response,
        statusCode: 403,
        code: 'account_not_verified',
      );
      expect(
        await viewModel.signIn(
          email: 'unverified@example.com',
          password: 'password',
          confirmDeviceWarning: _unexpectedWarning,
        ),
        isFalse,
      );
      expect(viewModel.verificationEmail, 'unverified@example.com');
      expect(store.isSignedIn, isFalse);
      expect(storage.savedTokens, isNull);
      viewModel.dispose();

      final reopened = SignInViewModel(store, DeviceSecurityService(checker));
      expect(reopened.verificationEmail, isNull);
      reopened.dispose();
    },
  );

  for (final status in DeviceSecurityStatus.values) {
    test(
      'disposal during ${status.name} check prevents authentication',
      () async {
        final check = Completer<DeviceSecurityStatus>();
        checker.pendingCheck = check.future;
        final attempt = viewModel.signIn(
          email: 'listener@example.com',
          password: 'password',
          confirmDeviceWarning: _unexpectedWarning,
        );

        viewModel.dispose();
        check.complete(status);

        expect(await attempt, isFalse);
        expect(repository.signInStarted.isCompleted, isFalse);
        expect(storage.saveStarted.isCompleted, isFalse);
        expect(store.isSignedIn, isFalse);
      },
    );
  }

  test('disposal while warning is open ignores Proceed', () async {
    checker.status = DeviceSecurityStatus.rootDetected;
    final warningShown = Completer<void>();
    final decision = Completer<bool>();
    final attempt = viewModel.signIn(
      email: 'listener@example.com',
      password: 'password',
      confirmDeviceWarning: (_) {
        warningShown.complete();
        return decision.future;
      },
    );
    await warningShown.future;

    viewModel.dispose();
    decision.complete(true);

    expect(await attempt, isFalse);
    expect(repository.signInStarted.isCompleted, isFalse);
    expect(storage.saveStarted.isCompleted, isFalse);
  });

  test('disposal during authentication prevents token persistence', () async {
    final response = Completer<TokenPair>();
    repository.pendingSignIn = response.future;
    final attempt = viewModel.signIn(
      email: 'listener@example.com',
      password: 'password',
      confirmDeviceWarning: _unexpectedWarning,
    );
    await repository.signInStarted.future;

    viewModel.dispose();
    response.complete(_tokens);

    expect(await attempt, isFalse);
    expect(storage.saveStarted.isCompleted, isFalse);
    expect(store.isSignedIn, isFalse);
  });

  test('disposal during token persistence removes the stale write', () async {
    final save = Completer<void>();
    storage.pendingSave = save.future;
    final attempt = viewModel.signIn(
      email: 'listener@example.com',
      password: 'password',
      confirmDeviceWarning: _unexpectedWarning,
    );
    await storage.saveStarted.future;

    viewModel.dispose();
    save.complete();

    expect(await attempt, isFalse);
    expect(storage.savedTokens, isNull);
    expect(store.isSignedIn, isFalse);
  });
}

Future<bool> _unexpectedWarning(DeviceSecurityStatus _) async =>
    fail('Unexpected device warning');

class _DeviceSecurityChecker implements DeviceSecurityChecker {
  DeviceSecurityStatus status = DeviceSecurityStatus.noIssuesDetected;
  Future<DeviceSecurityStatus>? pendingCheck;

  @override
  Future<DeviceSecurityStatus> checkStatus() async {
    if (pendingCheck case final pending?) return pending;
    return status;
  }
}

class _AuthRepository implements AuthRepository {
  @override
  Future<UserProfile> getProfile() => throw UnimplementedError();

  @override
  Future<void> signOut(TokenPair tokens) async {}

  @override
  Future<Duration?> requestPasswordReset(String email) =>
      throw UnimplementedError();
  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => throw UnimplementedError();

  @override
  Future<Duration?> requestVerificationCode(String email) =>
      throw UnimplementedError();

  @override
  Future<void> verifyEmail({required String email, required String code}) =>
      throw UnimplementedError();

  @override
  Future<Duration?> register({
    required String username,
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<TokenPair> refreshSession(String refreshToken) async => _tokens;

  final signInStarted = Completer<void>();
  Future<TokenPair>? pendingSignIn;
  RequestFailure? failure;

  @override
  Future<TokenPair> signIn({
    required String email,
    required String password,
  }) async {
    signInStarted.complete();
    if (failure case final error?) throw error;
    if (pendingSignIn case final pending?) return pending;
    return _tokens;
  }
}

class _TokenStorage implements SecureTokenStorage {
  bool restorationBlocked = false;
  @override
  Future<bool> isRestorationBlocked() async => restorationBlocked;
  @override
  Future<void> blockRestoration(bool blocked) async {
    restorationBlocked = blocked;
  }

  @override
  Future<TokenPair?> read() async => null;

  final saveStarted = Completer<void>();
  Future<void>? pendingSave;
  TokenPair? savedTokens;

  @override
  Future<void> save(TokenPair tokens) async {
    saveStarted.complete();
    await pendingSave;
    savedTokens = tokens;
  }

  @override
  Future<void> clear() async {
    savedTokens = null;
  }
}
