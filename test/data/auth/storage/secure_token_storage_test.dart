import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soundify/data/auth/storage/secure_token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'restoration guard survives a new storage instance and can be reset',
    () async {
      SharedPreferences.setMockInitialValues({});
      const storage = SecureTokenStorage(FlutterSecureStorage());
      expect(await storage.isRestorationBlocked(), isFalse);
      await storage.blockRestoration(true);
      const restarted = SecureTokenStorage(FlutterSecureStorage());
      expect(await restarted.isRestorationBlocked(), isTrue);
      await restarted.blockRestoration(false);
      expect(await storage.isRestorationBlocked(), isFalse);
    },
  );
}
