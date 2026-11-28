class TokenPairDto {
  const TokenPairDto({required this.access, required this.refresh});

  factory TokenPairDto.fromJson(Object? json) {
    if (json
        case {'access': final String access, 'refresh': final String refresh}
        when access.trim().isNotEmpty && refresh.trim().isNotEmpty) {
      return TokenPairDto(access: access, refresh: refresh);
    }
    throw const FormatException('Invalid token pair');
  }

  final String access;
  final String refresh;
}
