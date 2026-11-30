import '../../../data/auth/repositories/auth_repository.dart';
import '../../../core/errors/request_failure.dart';
import '../../../core/models/user_profile.dart';

enum VerificationFailure {
  invalidCode,
  freshCodeRequired,
  rateLimited,
  connection,
  failed,
}

enum RegistrationFailure {
  emailAlreadyExists,
  usernameAlreadyExists,
  invalidEmail,
  weakPassword,
  connection,
  failed,
}

class AccountService {
  AccountService(this._repository);

  final AuthRepository _repository;
  Future<UserProfile> getProfile() => _repository.getProfile();
  final Map<String, DateTime> _verificationResendTimes = {};

  Duration remainingVerificationResendDelay(String email, DateTime now) {
    final deadline = _verificationResendTimes[email];
    if (deadline == null || !deadline.isAfter(now)) return Duration.zero;
    return deadline.difference(now);
  }

  void deferVerificationResend(String email, DateTime until) {
    _verificationResendTimes[email] = until;
  }

  static Duration resendDelay(Duration? serverDelay) =>
      serverDelay ?? const Duration(seconds: 60);

  static RegistrationFailure registrationFailure(
    RequestFailure failure,
  ) => switch (failure) {
    RequestFailure(code: 'email_already_exists') =>
      RegistrationFailure.emailAlreadyExists,
    RequestFailure(code: 'username_already_exists') =>
      RegistrationFailure.usernameAlreadyExists,
    RequestFailure(code: 'invalid_email') => RegistrationFailure.invalidEmail,
    RequestFailure(code: 'weak_password') => RegistrationFailure.weakPassword,
    RequestFailure(
      kind: RequestFailureKind.connection || RequestFailureKind.timeout,
    ) =>
      RegistrationFailure.connection,
    _ => RegistrationFailure.failed,
  };

  static VerificationFailure verificationFailure(RequestFailure failure) =>
      switch (failure) {
        RequestFailure(statusCode: 429) => VerificationFailure.rateLimited,
        RequestFailure(code: 'invalid_otp') => VerificationFailure.invalidCode,
        RequestFailure(code: 'otp_expired' || 'otp_attempts_exceeded') =>
          VerificationFailure.freshCodeRequired,
        RequestFailure(
          kind: RequestFailureKind.connection || RequestFailureKind.timeout,
        ) =>
          VerificationFailure.connection,
        _ => VerificationFailure.failed,
      };

  Future<Duration> requestPasswordReset(String email) async =>
      resendDelay(await _repository.requestPasswordReset(email));

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _repository.resetPassword(
    email: email,
    code: code,
    newPassword: newPassword,
  );

  Future<Duration> requestVerificationCode(String email) async =>
      resendDelay(await _repository.requestVerificationCode(email));

  Future<void> verifyEmail({required String email, required String code}) =>
      _repository.verifyEmail(email: email, code: code);

  Future<Duration> register({
    required String username,
    required String email,
    required String password,
  }) async => resendDelay(
    await _repository.register(
      username: username,
      email: email,
      password: password,
    ),
  );
}
