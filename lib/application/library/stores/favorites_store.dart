import 'package:flutter/foundation.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/track.dart';
import '../../../data/library/repositories/favorites_repository.dart';

class FavoritesStore extends ChangeNotifier {
  FavoritesStore(this._repository);
  final FavoritesRepository _repository;
  final _knownTracks = <String, Track>{};
  final _liked = <String, bool>{};
  final _changedAt = <String, int>{};
  final _pending = <String>{};
  final _ids = <String>[];
  int _revision = 0;
  int _session = 0;
  bool _disposed = false;
  int? _nextPage = 1;
  bool _reloadPages = false;
  bool get hasMore => hasLoaded && _nextPage != null;
  bool isLoading = false;
  bool hasError = false;
  bool hasLoaded = false;
  int get revision => _revision;
  bool isLiked(String id) => _liked[id] ?? false;
  bool isPending(String id) => _pending.contains(id);
  List<Track> get tracks => List.unmodifiable([
    for (final id in _ids)
      if (isLiked(id)) _knownTracks[id]!,
  ]);

  void seed(Iterable<Track> tracks, {required int requestRevision}) {
    if (_disposed || requestRevision < _sessionRevision) return;
    for (final track in tracks) {
      _knownTracks[track.id] = track;
      if (!_pending.contains(track.id) &&
          (_changedAt[track.id] ?? -1) <= requestRevision) {
        _liked[track.id] = track.isFavorite;
      }
    }
    notifyListeners();
  }

  int _sessionRevision = 0;

  Future<void> setLiked(String id, bool liked) async {
    if (_disposed || isPending(id) || isLiked(id) == liked) return;
    final session = _session;
    final previous = isLiked(id);
    _liked[id] = liked;
    _changedAt[id] = ++_revision;
    _pending.add(id);
    if (liked && _knownTracks.containsKey(id) && !_ids.contains(id)) {
      _ids.insert(0, id);
    }
    notifyListeners();
    var confirmed = false;
    try {
      await _repository.setLiked(id, liked);
      confirmed = true;
    } catch (error) {
      if (_disposed || session != _session) return;
      if (!(liked &&
          error is RequestFailure &&
          error.statusCode == 409 &&
          error.code == 'already_favorited')) {
        _liked[id] = previous;
        rethrow;
      }
      confirmed = true;
    } finally {
      if (!_disposed && session == _session) {
        if (confirmed && hasMore) _reloadPages = true;
        _changedAt[id] = ++_revision;
        _pending.remove(id);
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (_disposed || isLoading || _nextPage == null) return;
    final session = _session;
    final requestRevision = revision;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final targetPage = _nextPage!;
      var pageNumber = _reloadPages ? 1 : targetPage;
      final tracks = <Track>[];
      while (true) {
        final page = await _repository.listFavorites(page: pageNumber);
        if (_disposed || session != _session) return;
        tracks.addAll(page.items);
        if (page.nextPage == null || page.nextPage! > targetPage) {
          seed(tracks, requestRevision: requestRevision);
          for (final track in tracks) {
            if (!_ids.contains(track.id)) _ids.add(track.id);
          }
          _nextPage = page.nextPage;
          _reloadPages = revision != requestRevision;
          break;
        }
        pageNumber = page.nextPage!;
      }
      hasLoaded = true;
    } catch (_) {
      if (!_disposed && session == _session) {
        hasError = true;
      }
    } finally {
      if (!_disposed && session == _session) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  void clear() {
    _session++;
    _sessionRevision = ++_revision;
    _knownTracks.clear();
    _liked.clear();
    _changedAt.clear();
    _pending.clear();
    _ids.clear();
    _nextPage = 1;
    _reloadPages = false;
    hasLoaded = false;
    isLoading = false;
    hasError = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
