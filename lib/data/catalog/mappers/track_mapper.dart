import '../../../core/models/track.dart';
import '../dtos/track_dto.dart';

Track mapTrack(TrackDto dto) => Track(
  id: dto.id,
  title: dto.title,
  artist: dto.artist,
  album: dto.album,
  coverUrl: dto.coverUrl,
  duration: Duration(seconds: dto.durationSeconds),
  streamUrl: dto.streamUrl,
  isFavorite: dto.isFavorite,
);
