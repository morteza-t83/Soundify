import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/stores/session_store.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/models/token_pair.dart';
import 'package:soundify/data/auth/repositories/auth_repository.dart';
import 'package:soundify/data/auth/storage/secure_token_storage.dart';

const _email = 'listener@example.com';
const _tokens = TokenPair(accessToken: 'access', refreshToken: 'refresh');

void main() {
  late _AuthRepository repository;
  late _TokenStorage storage;
  late SessionStore store;

  setUp(() {
    repository = _AuthRepository();
    storage = _TokenStorage();
    store = SessionStore(repository, storage);
    addTearDown(store.dispose);
  });

  test('passes the password unchanged and unlocks only after saving', () async {
    const password = '  رمزعبور123  ';
    final save = Completer<void>();
    storage.pendingSave = save.future;
    final publishedStates = <bool>[];
    store.addListener(() => publishedStates.add(store.isSignedIn));

    final result = store.signIn(email: _email, password: password);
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
        await store.signIn(email: _email, password: 'wrong'),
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
    final result = store.signIn(email: _email, password: 'password');
    await storage.saveStarted.future;
    save.completeError(Exception('Secure storage unavailable'));

    expect(await result, PasswordSignInResult.failed);
    expect(store.isSignedIn, isFalse);
    expect(store.accessToken, isNull);

    storage.pendingSave = null;
    expect(
      await store.signIn(email: _email, password: 'password'),
      PasswordSignInResult.signedIn,
    );
    expect(store.isSignedIn, isTrue);
  });
}

class _AuthRepository implements AuthRepository {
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

  @override
  Future<void> save(TokenPair tokens) async {
    if (!saveStarted.isCompleted) saveStarted.complete(tokens);
    await pendingSave;
  }
}
