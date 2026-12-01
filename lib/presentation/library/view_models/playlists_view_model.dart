import 'package:flutter/foundation.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../../core/models/playlist.dart';

class PlaylistsViewModel extends ChangeNotifier {
  PlaylistsViewModel(this.service);
  final PlaylistService service;
  List<Playlist> playlists = const [];
  int? _nextPage = 1;
  bool get hasMore => _nextPage != null;
  bool isLoading = false;
  bool hasError = false;
  bool _disposed = false;
  int _revision = 0;
  Future<void> loadMore() async {
    if (_disposed || isLoading || !hasMore) return;
    final revision = _revision;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final result = await service.listPlaylists(page: _nextPage!);
      if (_disposed || revision != _revision) return;
      playlists = List.unmodifiable(
        {
          for (final item in [...playlists, ...result.items]) item.id: item,
        }.values,
      );
      _nextPage = result.nextPage;
    } catch (_) {
      if (!_disposed && revision == _revision) hasError = true;
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  void applySaved(Playlist playlist) {
    if (_disposed) return;
    _revision++;
    _nextPage = 1;
    final exists = playlists.any((item) => item.id == playlist.id);
    playlists = List.unmodifiable(
      exists
          ? playlists.map((item) => item.id == playlist.id ? playlist : item)
          : [playlist, ...playlists],
    );
    notifyListeners();
  }

  void remove(int id) {
    if (_disposed) return;
    _revision++;
    _nextPage = 1;
    playlists = List.unmodifiable(playlists.where((item) => item.id != id));
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
