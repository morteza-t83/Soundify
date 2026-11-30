import '../../../core/models/playlist.dart';
import '../../catalog/mappers/track_mapper.dart';
import '../dtos/playlist_dto.dart';

Playlist mapPlaylist(PlaylistDto dto) => Playlist(
  id: dto.id,
  name: dto.name,
  description: dto.description,
  trackCount: dto.trackCount,
);
PlaylistDetail mapPlaylistDetail(PlaylistDto dto) => PlaylistDetail(
  playlist: mapPlaylist(dto),
  tracks: dto.tracks.map(mapTrack).toList(),
);
