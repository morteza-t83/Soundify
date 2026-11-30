import 'package:flutter/foundation.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../../core/models/playlist.dart';

class PlaylistDetailViewModel extends ChangeNotifier {
  PlaylistDetailViewModel(this._service, this.id);
  final PlaylistService _service;
  final int id;
  PlaylistDetail? detail;
  bool isLoading = false;
  bool hasError = false;
  bool _disposed = false;
  bool isMutating = false;
  Future<void> load() async {
    if (_disposed || isLoading) return;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final result = await _service.getPlaylist(id);
      if (!_disposed) detail = result;
    } catch (_) {
      if (!_disposed) hasError = true;
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<PlaylistTrackAddition> addTrack(String trackId) async {
    if (_disposed || isMutating || isLoading) {
      throw StateError('Playlist is busy');
    }
    isMutating = true;
    notifyListeners();
    try {
      final result = await _service.addTrack(id, trackId);
      if (!_disposed) await load();
      return result;
    } finally {
      if (!_disposed) {
        isMutating = false;
        notifyListeners();
      }
    }
  }

  Future<void> removeTrack(String trackId) async {
    if (_disposed || isMutating || isLoading) {
      throw StateError('Playlist is busy');
    }
    isMutating = true;
    notifyListeners();
    try {
      await _service.removeTrack(id, trackId);
      if (_disposed) return;
      final current = detail;
      if (current != null) {
        final tracks = current.tracks
            .where((track) => track.id != trackId)
            .toList();
        detail = PlaylistDetail(
          playlist: Playlist(
            id: current.playlist.id,
            name: current.playlist.name,
            description: current.playlist.description,
            trackCount: tracks.length,
          ),
          tracks: tracks,
        );
      }
    } finally {
      if (!_disposed) {
        isMutating = false;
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
