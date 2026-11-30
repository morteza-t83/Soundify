import '../../../core/models/page_result.dart';
import '../../../core/models/track.dart';
import '../../../data/catalog/repositories/catalog_repository.dart';

class CatalogService {
  const CatalogService(this._repository);
  final CatalogRepository _repository;
  Future<PageResult<Track>> listTracks({
    int page = 1,
    String? query,
    String? artist,
  }) => _repository.listTracks(page: page, query: query, artist: artist);
  Future<PageResult<Track>> listFeaturedTracks({int page = 1}) =>
      _repository.listFeaturedTracks(page: page);
}
