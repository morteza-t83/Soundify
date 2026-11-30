import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/account_service.dart';
import 'package:soundify/application/auth/services/device_security_service.dart';
import 'package:soundify/core/models/device_security_status.dart';
import 'package:soundify/core/models/user_profile.dart';
import 'package:soundify/data/auth/adapters/device_security_checker.dart';
import 'package:soundify/presentation/profile/view_models/profile_view_model.dart';

import '../../../data/auth/repositories/account_repository_fake.dart';

final _profile = UserProfile(
  id: 7,
  username: 'listener',
  email: 'listener@example.com',
  displayName: null,
  avatarUrl: null,
  isVerified: true,
  createdAt: DateTime(2026, 11, 13),
);

void main() {
  late AccountRepositoryFake repository;
  late ProfileViewModel model;

  setUp(() {
    repository = AccountRepositoryFake();
    model = ProfileViewModel(
      AccountService(repository),
      const DeviceSecurityService(_DeviceSecurityChecker()),
    );
  });

  test('profile failure keeps security visible and supports retry', () async {
    addTearDown(model.dispose);
    repository.pendingProfile = Future.error(Exception('offline'));
    await model.load();
    expect(model.hasFailed, isTrue);
    expect(model.isLoading, isFalse);
    expect(model.deviceStatus, DeviceSecurityStatus.rootDetected);

    repository.pendingProfile = Future.value(_profile);
    await model.load();
    expect(model.hasFailed, isFalse);
    expect(model.profile, same(_profile));
  });

  test('a temporary error preserves displayed account information', () async {
    addTearDown(model.dispose);
    repository.pendingProfile = Future.value(_profile);
    await model.load();
    repository.pendingProfile = Future.error(Exception('offline'));
    await model.load();
    expect(model.hasFailed, isTrue);
    expect(model.profile, same(_profile));
  });

  test('late profile completion after disposal is ignored', () async {
    final response = Completer<UserProfile>();
    repository.pendingProfile = response.future;
    final load = model.load();
    expect(model.isLoading, isTrue);
    model.dispose();
    response.complete(_profile);
    await load;
    expect(model.profile, isNull);
  });
}

class _DeviceSecurityChecker implements DeviceSecurityChecker {
  const _DeviceSecurityChecker();

  @override
  Future<DeviceSecurityStatus> checkStatus() async =>
      DeviceSecurityStatus.rootDetected;
}
