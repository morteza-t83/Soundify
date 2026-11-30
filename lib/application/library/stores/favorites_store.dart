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
    try {
      await _repository.setLiked(id, liked);
    } catch (error) {
      if (_disposed || session != _session) return;
      if (!(liked &&
          error is RequestFailure &&
          error.statusCode == 409 &&
          error.code == 'already_favorited')) {
        _liked[id] = previous;
        rethrow;
      }
    } finally {
      if (!_disposed && session == _session) {
        _changedAt[id] = ++_revision;
        _pending.remove(id);
        notifyListeners();
      }
    }
  }

  Future<void> load() async {
    if (_disposed || isLoading || hasLoaded) return;
    final session = _session;
    final requestRevision = revision;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final tracks = await _repository.listFavorites();
      if (_disposed || session != _session) {
        return;
      }
      seed(tracks, requestRevision: requestRevision);
      for (final track in tracks) {
        if (!_ids.contains(track.id)) _ids.add(track.id);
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
