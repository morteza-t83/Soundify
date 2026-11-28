import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/presentation/auth/validation/sign_in_email.dart';

void main() {
  test('accepts a 64-character local part and rejects a longer one', () {
    expect(isValidSignInEmail('${'a' * 64}@example.com'), isTrue);
    expect(isValidSignInEmail('${'a' * 65}@example.com'), isFalse);
  });

  test('accepts a 254-character address and rejects a longer one', () {
    final address = '${'a' * 64}@${'b' * 63}.${'c' * 63}.${'d' * 61}';

    expect(address.length, 254);
    expect(isValidSignInEmail(address), isTrue);
    expect(isValidSignInEmail('${address}d'), isFalse);
  });

  test('accepts a non-ASCII domain and rejects malformed addresses', () {
    expect(isValidSignInEmail('listener@نمونه.example'), isTrue);
    expect(isValidSignInEmail('listener..name@example.com'), isFalse);
    expect(isValidSignInEmail('listener'), isFalse);
  });
}
