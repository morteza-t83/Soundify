import '../../../core/models/user_profile.dart';
import '../dtos/user_profile_dto.dart';

UserProfile mapUserProfile(UserProfileDto dto) => UserProfile(
  id: dto.id,
  username: dto.username,
  email: dto.email,
  displayName: dto.displayName,
  avatarUrl: dto.avatarUrl,
  isVerified: dto.isVerified,
  createdAt: dto.createdAt,
);
