import '../../../core/models/page_result.dart';
import '../../../core/models/track.dart';

abstract interface class CatalogRepository {
  Future<Track> getTrack(String id);

  Future<PageResult<Track>> listTracks({
    int page = 1,
    String? query,
    String? artist,
  });
  Future<PageResult<Track>> listFeaturedTracks({int page = 1});
}
