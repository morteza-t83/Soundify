import '../../../core/models/page_result.dart';
import '../../../core/models/playlist.dart';
import '../../../data/library/repositories/playlist_repository.dart';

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

  Future<void> deletePlaylist(int id) => _repository.deletePlaylist(id);
}
