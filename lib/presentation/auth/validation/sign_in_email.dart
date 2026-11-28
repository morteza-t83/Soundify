const _emailAtom = r"[a-zA-Z0-9!#$%&'*+/=?^_`{|}~-]+";
const _domainLabel = r'[\p{L}\p{N}](?:[\p{L}\p{N}-]{0,61}[\p{L}\p{N}])?';
final _emailPattern = RegExp(
  '^$_emailAtom(?:\\.$_emailAtom)*@$_domainLabel(?:\\.$_domainLabel)+\$',
  unicode: true,
);

bool isValidSignInEmail(String email) {
  final localPartLength = email.indexOf('@');
  return email.length <= 254 &&
      localPartLength > 0 &&
      localPartLength <= 64 &&
      _emailPattern.hasMatch(email);
}
