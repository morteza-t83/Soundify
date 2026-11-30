import 'package:soundify/core/models/user_profile.dart';
import 'package:soundify/core/models/token_pair.dart';
import 'package:soundify/data/auth/repositories/auth_repository.dart';

class AccountRepositoryFake implements AuthRepository {
  @override
  Future<UserProfile> getProfile() => pendingProfile!;

  Future<UserProfile>? pendingProfile;

  @override
  Future<void> signOut(TokenPair tokens) async {}

  @override
  Future<Duration?> requestPasswordReset(String email) =>
      requestVerificationCode(email);
  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    registeredPassword = newPassword;
    await verifyEmail(email: email, code: code);
  }

  Duration? delay;
  String? registeredEmail;
  String? registeredUsername;
  String? registeredPassword;
  int resendCalls = 0;
  Future<Duration?>? pendingResend;
  Future<void>? pendingVerification;
  Object? failure;
  String? verifiedEmail;
  String? verifiedCode;

  @override
  Future<Duration?> register({
    required String username,
    required String email,
    required String password,
  }) async {
    registeredEmail = email;
    registeredUsername = username;
    registeredPassword = password;
    if (failure case final error?) throw error;
    return delay;
  }

  @override
  Future<Duration?> requestVerificationCode(String email) async {
    resendCalls++;
    if (failure case final error?) throw error;
    if (pendingResend case final pending?) return pending;
    return delay;
  }

  @override
  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    verifiedEmail = email;
    verifiedCode = code;
    if (failure case final error?) throw error;
    await pendingVerification;
  }

  @override
  Future<TokenPair> signIn({required String email, required String password}) =>
      throw StateError('Account verification must not sign in');

  @override
  Future<TokenPair> refreshSession(String refreshToken) =>
      throw StateError('Account verification must not refresh a session');
}
