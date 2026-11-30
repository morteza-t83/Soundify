import '../../../core/models/page_result.dart';
import '../../../core/models/track.dart';

abstract interface class FavoritesRepository {
  Future<PageResult<Track>> listFavorites({int page = 1});
  Future<void> setLiked(String trackId, bool liked);
}
