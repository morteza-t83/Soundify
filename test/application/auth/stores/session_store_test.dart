import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/device_security_service.dart';
import 'package:soundify/application/auth/stores/session_store.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/models/device_security_status.dart';
import 'package:soundify/core/models/token_pair.dart';
import 'package:soundify/data/auth/adapters/device_security_checker.dart';
import 'package:soundify/data/auth/repositories/auth_repository.dart';
import 'package:soundify/data/auth/storage/secure_token_storage.dart';

const _email = 'listener@example.com';
const _tokens = TokenPair(accessToken: 'access', refreshToken: 'refresh');

void main() {
  late _AuthRepository repository;
  late _TokenStorage storage;
  late _DeviceSecurityChecker deviceSecurity;
  late SessionStore store;

  setUp(() {
    repository = _AuthRepository();
    storage = _TokenStorage();
    deviceSecurity = _DeviceSecurityChecker();
    store = SessionStore(
      repository,
      storage,
      DeviceSecurityService(deviceSecurity),
    );
    addTearDown(store.dispose);
  });

  test('passes the password unchanged and unlocks only after saving', () async {
    const password = '  رمزعبور123  ';
    final save = Completer<void>();
    storage.pendingSave = save.future;
    final publishedStates = <bool>[];
    store.addListener(() => publishedStates.add(store.isSignedIn));

    final result = store.signIn(
      email: _email,
      password: password,
      isAttemptActive: _attemptIsActive,
      confirmDeviceWarning: _unexpectedWarning,
    );
    expect(await storage.saveStarted.future, same(_tokens));
    expect(repository.receivedPassword, password);
    expect(store.isSignedIn, isFalse);
    expect(store.accessToken, isNull);
    expect(publishedStates, isEmpty);

    save.complete();
    expect(await result, PasswordSignInResult.signedIn);
    expect(store.accessToken, _tokens.accessToken);
    expect(publishedStates, [true]);
  });

  test(
    'rejected credentials leave the session locked without saving',
    () async {
      repository.failure = const RequestFailure(
        kind: RequestFailureKind.response,
        statusCode: 400,
        code: 'invalid_credentials',
      );

      expect(
        await store.signIn(
          email: _email,
          password: 'wrong',
          isAttemptActive: _attemptIsActive,
          confirmDeviceWarning: _unexpectedWarning,
        ),
        PasswordSignInResult.invalidCredentials,
      );
      expect(store.isSignedIn, isFalse);
      expect(store.accessToken, isNull);
      expect(storage.saveStarted.isCompleted, isFalse);
    },
  );

  test('a failed token write keeps access locked and allows retry', () async {
    final save = Completer<void>();
    storage.pendingSave = save.future;
    final result = store.signIn(
      email: _email,
      password: 'password',
      isAttemptActive: _attemptIsActive,
      confirmDeviceWarning: _unexpectedWarning,
    );
    await storage.saveStarted.future;
    save.completeError(Exception('Secure storage unavailable'));

    expect(await result, PasswordSignInResult.failed);
    expect(store.isSignedIn, isFalse);
    expect(store.accessToken, isNull);

    storage.pendingSave = null;
    expect(
      await store.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: _attemptIsActive,
        confirmDeviceWarning: _unexpectedWarning,
      ),
      PasswordSignInResult.signedIn,
    );
    expect(store.isSignedIn, isTrue);
  });

  for (final status in [
    DeviceSecurityStatus.rootDetected,
    DeviceSecurityStatus.emulatorDetected,
    DeviceSecurityStatus.rootAndEmulatorDetected,
  ]) {
    test('waits for confirmation on ${status.name} and allows retry', () async {
      deviceSecurity.status = status;
      final warningShown = Completer<DeviceSecurityStatus>();
      final decision = Completer<bool>();
      final attempt = store.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: _attemptIsActive,
        confirmDeviceWarning: (status) {
          warningShown.complete(status);
          return decision.future;
        },
      );

      expect(await warningShown.future, status);
      expect(repository.receivedPassword, isNull);
      decision.complete(false);
      expect(await attempt, PasswordSignInResult.cancelled);
      expect(storage.saveStarted.isCompleted, isFalse);
      expect(store.isSignedIn, isFalse);

      expect(
        await store.signIn(
          email: _email,
          password: 'password',
          isAttemptActive: _attemptIsActive,
          confirmDeviceWarning: (status) async {
            expect(status, deviceSecurity.status);
            return true;
          },
        ),
        PasswordSignInResult.signedIn,
      );
    });
  }

  test(
    'refresh callers share work and wait for rotated tokens to be saved',
    () async {
      await store.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: _attemptIsActive,
        confirmDeviceWarning: _unexpectedWarning,
      );
      final response = Completer<TokenPair>();
      final save = Completer<void>();
      final refreshSaveStarted = Completer<void>();
      repository.pendingRefresh = response.future;
      storage.pendingSave = save.future;
      storage.onSave = () => refreshSaveStarted.complete();
      final first = store.refreshAccessToken('access');
      final second = store.refreshAccessToken('access');
      expect(first, same(second));
      expect(repository.refreshCalls, 1);
      response.complete(
        const TokenPair(
          accessToken: 'rotated',
          refreshToken: 'rotated-refresh',
        ),
      );
      await refreshSaveStarted.future;
      expect(store.accessToken, 'access');
      save.complete();
      expect(await first, 'rotated');
      expect(await second, 'rotated');
      expect(store.sessionVersion, 1);
      expect(await store.refreshAccessToken('access'), 'rotated');
      expect(repository.refreshCalls, 1);
    },
  );

  test('a refresh response after disposal cannot save tokens', () async {
    final disposable = SessionStore(
      repository,
      storage,
      DeviceSecurityService(deviceSecurity),
    );
    await disposable.signIn(
      email: _email,
      password: 'password',
      isAttemptActive: _attemptIsActive,
      confirmDeviceWarning: _unexpectedWarning,
    );
    final response = Completer<TokenPair>();
    repository.pendingRefresh = response.future;
    var writes = 0;
    storage.onSave = () => writes++;
    final refresh = disposable.refreshAccessToken('access');
    disposable.dispose();
    response.complete(
      const TokenPair(accessToken: 'rotated', refreshToken: 'rotated-refresh'),
    );
    expect(await refresh, isNull);
    expect(writes, 0);
  });

  test(
    'a failed refresh token write preserves access and allows retry',
    () async {
      await store.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: _attemptIsActive,
        confirmDeviceWarning: _unexpectedWarning,
      );
      final save = Completer<void>();
      final saveStarted = Completer<void>();
      storage.pendingSave = save.future;
      storage.onSave = () => saveStarted.complete();
      final refresh = store.refreshAccessToken('access');
      final failed = expectLater(refresh, throwsA(isA<Exception>()));
      await saveStarted.future;
      save.completeError(Exception('Storage unavailable'));
      await failed;
      expect(store.accessToken, 'access');
      storage.pendingSave = null;
      storage.onSave = null;
      expect(await store.refreshAccessToken('access'), 'access');
      expect(repository.refreshCalls, 2);
    },
  );

  test('a device check that finishes after disposal is ignored', () async {
    final check = Completer<DeviceSecurityStatus>();
    deviceSecurity.pendingCheck = check.future;
    final disposableStore = SessionStore(
      repository,
      storage,
      DeviceSecurityService(deviceSecurity),
    );
    final reportedStatuses = <DeviceSecurityStatus>[];
    final warnings = <DeviceSecurityStatus>[];
    final attempt = disposableStore.signIn(
      email: _email,
      password: 'password',
      isAttemptActive: _attemptIsActive,
      confirmDeviceWarning: (status) async {
        warnings.add(status);
        return true;
      },
      onDeviceStatus: reportedStatuses.add,
    );

    disposableStore.dispose();
    check.complete(DeviceSecurityStatus.rootDetected);

    expect(await attempt, PasswordSignInResult.failed);
    expect(reportedStatuses, isEmpty);
    expect(warnings, isEmpty);
    expect(repository.receivedPassword, isNull);
    expect(storage.saveStarted.isCompleted, isFalse);
  });
}

bool _attemptIsActive() => true;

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
  Future<TokenPair>? pendingRefresh;
  int refreshCalls = 0;

  @override
  Future<TokenPair> refreshSession(String refreshToken) async {
    refreshCalls++;
    expect(refreshToken, _tokens.refreshToken);
    return pendingRefresh ?? Future.value(_tokens);
  }

  RequestFailure? failure;
  String? receivedPassword;

  @override
  Future<TokenPair> signIn({
    required String email,
    required String password,
  }) async {
    receivedPassword = password;
    if (failure case final failure?) throw failure;
    return _tokens;
  }
}

class _TokenStorage implements SecureTokenStorage {
  final saveStarted = Completer<TokenPair>();
  Future<void>? pendingSave;
  void Function()? onSave;

  @override
  Future<void> save(TokenPair tokens) async {
    onSave?.call();
    if (!saveStarted.isCompleted) saveStarted.complete(tokens);
    await pendingSave;
  }

  @override
  Future<void> clear() async {}
}
