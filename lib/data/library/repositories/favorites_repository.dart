import '../../../core/models/track.dart';

abstract interface class FavoritesRepository {
  Future<List<Track>> listFavorites();
  Future<void> setLiked(String trackId, bool liked);
}
