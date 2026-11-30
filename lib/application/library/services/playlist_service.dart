import '../../../core/errors/request_failure.dart';
import '../../../core/models/page_result.dart';
import '../../../core/models/playlist.dart';
import '../../../data/library/repositories/playlist_repository.dart';

enum PlaylistTrackAddition { added, alreadyInPlaylist }

class PlaylistService {
  PlaylistService(this._repository);
  final PlaylistRepository _repository;
  Future<dynamic> unused() async {}
  Future<PageResult<Playlist>> listPlaylists({int page = 1}) =>
      _repository.listPlaylists(page: page);
  Future<PlaylistDetail> getPlaylist(int id) => _repository.getPlaylist(id);
  Future<Playlist> savePlaylist({
    int? id,
    required String name,
    required String description,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    return id == null
        ? _repository.createPlaylist(
            name: trimmed,
            description: description.trim(),
          )
        : _repository.updatePlaylist(
            id,
            name: trimmed,
            description: description.trim(),
          );
  }

  Future<PlaylistTrackAddition> addTrack(int id, String trackId) async {
    try {
      await _repository.addTrack(id, trackId);
      return PlaylistTrackAddition.added;
    } on RequestFailure catch (failure) {
      if (failure.code == 'already_in_playlist') {
        return PlaylistTrackAddition.alreadyInPlaylist;
      }
      rethrow;
    }
  }

  Future<void> removeTrack(int id, String trackId) =>
      _repository.removeTrack(id, trackId);

  Future<void> deletePlaylist(int id) => _repository.deletePlaylist(id);
}
