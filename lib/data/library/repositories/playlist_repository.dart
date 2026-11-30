import '../../../core/models/page_result.dart';
import '../../../core/models/playlist.dart';

abstract interface class PlaylistRepository {
  Future<PageResult<Playlist>> listPlaylists({int page = 1});
  Future<PlaylistDetail> getPlaylist(int id);
  Future<Playlist> createPlaylist({
    required String name,
    required String description,
  });
  Future<Playlist> updatePlaylist(
    int id, {
    required String name,
    required String description,
  });
  Future<void> deletePlaylist(int id);
  Future<void> addTrack(int id, String trackId);
  Future<void> removeTrack(int id, String trackId);
}
