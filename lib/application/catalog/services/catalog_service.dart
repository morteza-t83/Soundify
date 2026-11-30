import '../../../core/models/page_result.dart';
import '../../../core/models/track.dart';
import '../../../data/catalog/repositories/catalog_repository.dart';
import '../../library/stores/favorites_store.dart';

class CatalogService {
  const CatalogService(this._repository, {this.favorites});
  final CatalogRepository _repository;
  final FavoritesStore? favorites;
  Future<Track> getTrack(String id) async {
    final revision = favorites?.revision;
    final track = await _repository.getTrack(id);
    if (revision != null) {
      favorites!.seed([track], requestRevision: revision);
    }
    return track;
  }

  Future<PageResult<Track>> listTracks({
    int page = 1,
    String? query,
    String? artist,
  }) => _load(
    () => _repository.listTracks(page: page, query: query, artist: artist),
  );
  Future<PageResult<Track>> listFeaturedTracks({int page = 1}) =>
      _load(() => _repository.listFeaturedTracks(page: page));

  Future<PageResult<Track>> _load(
    Future<PageResult<Track>> Function() request,
  ) async {
    final revision = favorites?.revision;
    final page = await request();
    if (revision != null) {
      favorites!.seed(page.items, requestRevision: revision);
    }
    return page;
  }
}
