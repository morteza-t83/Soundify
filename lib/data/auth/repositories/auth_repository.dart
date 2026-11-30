import '../../../core/models/token_pair.dart';

abstract interface class AuthRepository {
  Future<Duration?> register({
    required String username,
    required String email,
    required String password,
  });
  Future<TokenPair> signIn({required String email, required String password});
  Future<Duration?> requestVerificationCode(String email);
  Future<void> verifyEmail({required String email, required String code});
  Future<TokenPair> refreshSession(String refreshToken);
}
