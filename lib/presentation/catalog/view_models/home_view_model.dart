import 'package:flutter/foundation.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../../core/models/page_result.dart';
import '../../../core/models/track.dart';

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

class CatalogSectionState extends ChangeNotifier {
  CatalogSectionState(this._loadPage);
  final Future<PageResult<Track>> Function(int) _loadPage;
  List<Track> _tracks = const [];
  List<Track> get tracks => _tracks;
  int? _nextPage = 1;
  bool get hasMore => _nextPage != null;
  bool isLoading = false;
  bool hasError = false;
  bool _disposed = false;

  Future<void> loadMore() async {
    if (_disposed || isLoading || _nextPage == null) return;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final page = await _loadPage(_nextPage!);
      if (_disposed) return;
      _tracks = List.unmodifiable([..._tracks, ...page.items]);
      _nextPage = page.nextPage;
    } catch (_) {
      if (_disposed) return;
      hasError = true;
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
