import '../../../core/models/token_pair.dart';

abstract interface class AuthRepository {
  Future<TokenPair> signIn({required String email, required String password});
}
