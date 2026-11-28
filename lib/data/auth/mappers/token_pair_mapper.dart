import '../../../core/models/token_pair.dart';
import '../dtos/token_pair_dto.dart';

TokenPair mapTokenPair(TokenPairDto dto) =>
    TokenPair(accessToken: dto.access, refreshToken: dto.refresh);
