import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../../core/models/track.dart';
import 'catalog_section_state.dart';

class TrackSearchViewModel extends ChangeNotifier {
  TrackSearchViewModel(this._service);

  final CatalogService _service;
  Timer? _debounce;
  CatalogSectionState? _results;
  bool _disposed = false;
  int _queryVersion = 0;

  List<Track> get tracks => _results?.tracks ?? const [];
  bool get canSearch => _results != null;
  bool get hasMore => _results?.hasMore ?? false;
  bool get isLoading =>
      (_debounce?.isActive ?? false) || (_results?.isLoading ?? false);
  bool get hasError => _results?.hasError ?? false;

  void updateQuery(String query) {
    if (_disposed) return;
    final version = ++_queryVersion;
    _debounce?.cancel();
    _results?.removeListener(notifyListeners);
    _results?.dispose();
    _results = null;
    final trimmedQuery = query.trim();
    if (trimmedQuery.isNotEmpty) {
      final results = CatalogSectionState(
        (page) => _service.listTracks(
          page: page,
          query: trimmedQuery,
          isCurrent: () => !_disposed && version == _queryVersion,
        ),
      );
      _results = results;
      results.addListener(notifyListeners);
      _debounce = Timer(const Duration(milliseconds: 300), results.loadMore);
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_disposed || (_debounce?.isActive ?? false)) return;
    await _results?.loadMore();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _results?.removeListener(notifyListeners);
    _results?.dispose();
    super.dispose();
  }
}
