import 'package:soundify/application/auth/services/biometric_sign_in_service.dart';
import 'package:soundify/data/auth/adapters/biometric_authenticator.dart';
import 'package:soundify/data/preferences/storage/biometric_preferences.dart';

import 'package:soundify/core/models/user_profile.dart';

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

  group('biometric unlock', () {
    late _Biometrics biometrics;
    late _Preferences preferences;
    late SessionStore locked;
    setUp(() {
      biometrics = _Biometrics();
      preferences = _Preferences();
      storage.saved = _tokens;
      locked = SessionStore(
        repository,
        storage,
        DeviceSecurityService(deviceSecurity),
        biometrics: BiometricSignInService(biometrics, preferences),
      );
      addTearDown(locked.dispose);
    });
    Future<PasswordSignInResult> unlock() => locked.unlockWithBiometrics(
      reason: 'Unlock',
      isAttemptActive: () => true,
      confirmDeviceWarning: (_) async => false,
    );

    test(
      'saved tokens stay locked until profile verification completes',
      () async {
        await locked.loadSavedSession();
        expect(locked.isSignedIn, false);
        expect(locked.accessToken, null);
        final profile = Completer<UserProfile>();
        repository.pendingProfile = profile.future;
        final result = unlock();
        await Future<void>.delayed(Duration.zero);
        expect(locked.isSignedIn, false);
        expect(locked.accessToken, 'access');
        profile.complete(
          UserProfile(
            id: 1,
            displayName: null,
            avatarUrl: null,
            createdAt: DateTime(2026),
            username: 'listener',
            email: _email,
            isVerified: true,
          ),
        );
        expect(await result, PasswordSignInResult.signedIn);
        expect(locked.isSignedIn, true);
      },
    );

    test('sign-out during verification prevents a late unlock', () async {
      await locked.loadSavedSession();
      final profile = Completer<UserProfile>();
      repository.pendingProfile = profile.future;
      final result = unlock();
      await Future<void>.delayed(Duration.zero);
      await locked.signOut();
      profile.complete(
        UserProfile(
          id: 1,
          username: 'listener',
          email: _email,
          displayName: null,
          avatarUrl: null,
          isVerified: true,
          createdAt: DateTime(2026),
        ),
      );
      expect(await result, PasswordSignInResult.cancelled);
      expect(locked.isSignedIn, false);
      expect(locked.canRetryBiometrics, false);
      expect(storage.saved, null);
    });

    test(
      'cancellation and device warning cancellation never access profile',
      () async {
        await locked.loadSavedSession();
        deviceSecurity.status = DeviceSecurityStatus.rootDetected;
        expect(await unlock(), PasswordSignInResult.cancelled);
        expect(biometrics.prompts, 0);
        deviceSecurity.status = DeviceSecurityStatus.noIssuesDetected;
        biometrics.success = false;
        expect(await unlock(), PasswordSignInResult.cancelled);
        expect(locked.canRetryBiometrics, true);
        expect(locked.accessToken, null);
      },
    );

    test(
      'temporary verification failure preserves saved session for retry',
      () async {
        await locked.loadSavedSession();
        repository.profileFailure = const RequestFailure(
          kind: RequestFailureKind.connection,
        );
        final result = await unlock();
        expect(result, PasswordSignInResult.connectionFailed);
        expect(locked.isSignedIn, false);
        expect(locked.accessToken, null);
        expect(storage.saved, same(_tokens));
        expect(locked.canRetryBiometrics, true);
      },
    );

    test('rejected verification clears saved tokens', () async {
      await locked.loadSavedSession();
      repository.profileFailure = const RequestFailure(
        kind: RequestFailureKind.response,
        statusCode: 401,
      );
      await unlock();
      expect(storage.saved, null);
      expect(locked.canRetryBiometrics, false);
      expect(locked.isSignedIn, false);
    });

    test(
      'disabled unavailable or missing sessions use password sign-in',
      () async {
        preferences.enabled = false;
        await locked.loadSavedSession();
        expect(locked.canRetryBiometrics, false);
        preferences.enabled = true;
        biometrics.available = false;
        await locked.loadSavedSession();
        expect(locked.canRetryBiometrics, false);
        biometrics.available = true;
        storage.saved = null;
        await locked.loadSavedSession();
        expect(locked.canRetryBiometrics, false);
        expect(biometrics.prompts, 0);
      },
    );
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

  test('failed sign-out deletion blocks restoration after restart', () async {
    await store.signIn(
      email: 'a@b.com',
      password: 'password',
      isAttemptActive: () => true,
      confirmDeviceWarning: (_) async => true,
    );
    storage.clearFailure = Exception('storage unavailable');
    await expectLater(store.signOut(), throwsException);
    expect(storage.saved, isNotNull);
    final restarted = SessionStore(
      repository,
      storage,
      DeviceSecurityService(deviceSecurity),
      biometrics: BiometricSignInService(_Biometrics(), _Preferences()),
    );
    await restarted.loadSavedSession();
    expect(restarted.canRetryBiometrics, isFalse);
    restarted.dispose();
  });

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
    expect(storage.saved, same(_tokens));
    expect(storage.clears, 0);
  });

  test(
    'sign-out waits for an existing token write before clearing storage',
    () async {
      await store.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: _attemptIsActive,
        confirmDeviceWarning: _unexpectedWarning,
      );
      final save = Completer<void>();
      final started = Completer<void>();
      storage.pendingSave = save.future;
      storage.onSave = started.complete;
      final refresh = store.refreshAccessToken('access');
      await started.future;

      final signOut = store.signOut();
      expect(store.isSignedIn, isFalse);
      expect(storage.clears, 0);
      save.complete();
      expect(await refresh, isNull);
      await signOut;
      expect(storage.saved, isNull);
      expect(storage.clears, 1);

      storage.pendingSave = null;
      storage.onSave = null;
      expect(
        await store.signIn(
          email: _email,
          password: 'password',
          isAttemptActive: _attemptIsActive,
          confirmDeviceWarning: _unexpectedWarning,
        ),
        PasswordSignInResult.signedIn,
      );
      expect(await store.refreshAccessToken('access'), 'access');
    },
  );

  test(
    'an old refresh cannot replace or release a new session refresh',
    () async {
      Future<PasswordSignInResult> signIn() => store.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: _attemptIsActive,
        confirmDeviceWarning: _unexpectedWarning,
      );
      await signIn();
      final oldResponse = Completer<TokenPair>();
      repository.pendingRefresh = oldResponse.future;
      final oldRefresh = store.refreshAccessToken('access');
      await store.signOut();
      await signIn();
      final newResponse = Completer<TokenPair>();
      repository.pendingRefresh = newResponse.future;
      final newRefresh = store.refreshAccessToken('access');
      oldResponse.complete(
        const TokenPair(accessToken: 'old', refreshToken: 'old-refresh'),
      );
      expect(await oldRefresh, isNull);
      expect(store.refreshAccessToken('access'), same(newRefresh));
      newResponse.complete(
        const TokenPair(accessToken: 'new', refreshToken: 'new-refresh'),
      );
      expect(await newRefresh, 'new');
      expect(storage.saved?.accessToken, 'new');
      expect(repository.refreshCalls, 2);
    },
  );

  test(
    'disposal during a refresh write preserves rotated credentials',
    () async {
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
      const rotated = TokenPair(
        accessToken: 'rotated',
        refreshToken: 'rotated-refresh',
      );
      repository.pendingRefresh = Future.value(rotated);
      final save = Completer<void>();
      final started = Completer<void>();
      storage.pendingSave = save.future;
      storage.onSave = started.complete;

      final refresh = disposable.refreshAccessToken('access');
      await started.future;
      disposable.dispose();
      save.complete();

      expect(await refresh, isNull);
      expect(disposable.accessToken, isNull);
      expect(storage.saved, same(rotated));
      expect(storage.clears, 0);
    },
  );

  test(
    'store disposal during sign-in persistence does not clear storage',
    () async {
      final disposable = SessionStore(
        repository,
        storage,
        DeviceSecurityService(deviceSecurity),
      );
      final save = Completer<void>();
      storage.pendingSave = save.future;
      var active = true;
      final attempt = disposable.signIn(
        email: _email,
        password: 'password',
        isAttemptActive: () => active,
        confirmDeviceWarning: _unexpectedWarning,
      );
      await storage.saveStarted.future;
      disposable.dispose();
      active = false;
      save.complete();

      expect(await attempt, PasswordSignInResult.failed);
      expect(storage.saved, same(_tokens));
      expect(storage.clears, 0);
    },
  );

  for (final status in [401, 403]) {
    test(
      'refresh $status survives a secure-storage deletion failure',
      () async {
        await store.signIn(
          email: _email,
          password: 'password',
          isAttemptActive: _attemptIsActive,
          confirmDeviceWarning: _unexpectedWarning,
        );
        final rejection = RequestFailure(
          kind: RequestFailureKind.response,
          statusCode: status,
          code: 'invalid_refresh',
          retryAfter: const Duration(seconds: 7),
        );
        final response = Completer<TokenPair>();
        repository.pendingRefresh = response.future;
        storage.clearFailure = Exception('Storage unavailable');
        final refresh = store.refreshAccessToken('access');
        final failed = expectLater(refresh, throwsA(same(rejection)));
        response.completeError(rejection);

        await failed;
        expect(store.isSignedIn, isFalse);
        expect(store.accessToken, isNull);
        expect(store.sessionVersion, 2);
        expect(storage.clears, 1);
        expect(
          await store.signIn(
            email: _email,
            password: 'password',
            isAttemptActive: _attemptIsActive,
            confirmDeviceWarning: _unexpectedWarning,
          ),
          PasswordSignInResult.signedIn,
        );
      },
    );
  }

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
  @override
  Future<UserProfile> getProfile() async {
    if (profileFailure case final failure?) throw failure;
    return pendingProfile!;
  }

  RequestFailure? profileFailure;
  Future<UserProfile>? pendingProfile;

  @override
  Future<void> signOut(TokenPair tokens) async {
    throw Exception('offline');
  }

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
  bool restorationBlocked = false;
  @override
  Future<bool> isRestorationBlocked() async => restorationBlocked;
  @override
  Future<void> blockRestoration(bool blocked) async {
    restorationBlocked = blocked;
  }

  @override
  Future<TokenPair?> read() async => saved;

  final saveStarted = Completer<TokenPair>();
  Future<void>? pendingSave;
  void Function()? onSave;
  TokenPair? saved;
  int clears = 0;
  Exception? clearFailure;

  @override
  Future<void> save(TokenPair tokens) async {
    onSave?.call();
    if (!saveStarted.isCompleted) saveStarted.complete(tokens);
    await pendingSave;
    saved = tokens;
  }

  @override
  Future<void> clear() async {
    clears++;
    if (clearFailure case final failure?) throw failure;
    saved = null;
  }
}

class _Biometrics implements BiometricAuthenticator {
  bool available = true;
  bool success = true;
  int prompts = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return success;
  }
}

class _Preferences extends BiometricPreferences {
  bool enabled = true;
  @override
  Future<bool> isEnabled() async => enabled;
  @override
  Future<void> setEnabled(bool value) async {
    enabled = value;
  }
}
