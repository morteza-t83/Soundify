import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/account_service.dart';

import '../../../data/auth/repositories/account_repository_fake.dart';

void main() {
  test(
    'registration defaults to 60 seconds without creating a session',
    () async {
      final repository = AccountRepositoryFake();
      final service = AccountService(repository);

      expect(
        await service.register(
          username: 'listener',
          email: 'listener@example.com',
          password: 'password',
        ),
        const Duration(seconds: 60),
      );
      expect(repository.registeredEmail, 'listener@example.com');
      expect(repository.registeredUsername, 'listener');
      expect(repository.registeredPassword, 'password');

      repository.delay = const Duration(seconds: 12);
      expect(
        await service.register(
          username: 'listener',
          email: 'listener@example.com',
          password: 'password',
        ),
        const Duration(seconds: 12),
      );
    },
  );
}
