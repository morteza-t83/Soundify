import '../../../core/models/token_pair.dart';
import '../../../core/models/user_profile.dart';

abstract interface class AuthRepository {
  Future<Duration?> register({
    required String username,
    required String email,
    required String password,
  });
  Future<TokenPair> signIn({required String email, required String password});
  Future<Duration?> requestVerificationCode(String email);
  Future<void> verifyEmail({required String email, required String code});
  Future<Duration?> requestPasswordReset(String email);
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
  Future<TokenPair> refreshSession(String refreshToken);
  Future<void> signOut(TokenPair tokens);
  Future<UserProfile> getProfile();
}
