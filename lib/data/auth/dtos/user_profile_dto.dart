class UserProfileDto {
  const UserProfileDto({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    required this.avatarUrl,
    required this.isVerified,
    required this.createdAt,
  });

  factory UserProfileDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic> ||
        json['id'] is! int ||
        json['username'] is! String ||
        json['email'] is! String ||
        json['is_verified'] is! bool ||
        json['created_at'] is! String ||
        (json['display_name'] != null && json['display_name'] is! String) ||
        (json['avatar_url'] != null && json['avatar_url'] is! String)) {
      throw const FormatException('Invalid user profile');
    }
    return UserProfileDto(
      id: json['id'] as int,
      username: json['username'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isVerified: json['is_verified'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int id;
  final String username;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  final bool isVerified;
  final DateTime createdAt;
}
