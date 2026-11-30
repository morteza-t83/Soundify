import '../../../application/catalog/services/catalog_service.dart';
import 'catalog_section_state.dart';

class HomeViewModel {
  HomeViewModel(CatalogService service)
    : featured = CatalogSectionState(
        (page) => service.listFeaturedTracks(page: page),
      ),
      allTracks = CatalogSectionState((page) => service.listTracks(page: page));
  final CatalogSectionState featured;
  final CatalogSectionState allTracks;
  Future<void> load() =>
      Future.wait([featured.loadMore(), allTracks.loadMore()]);
  void dispose() {
    featured.dispose();
    allTracks.dispose();
  }
}
