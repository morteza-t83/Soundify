class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    required this.avatarUrl,
    required this.isVerified,
    required this.createdAt,
  });

  final int id;
  final String username;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  final bool isVerified;
  final DateTime createdAt;
}
