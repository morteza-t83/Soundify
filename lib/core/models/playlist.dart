import 'track.dart';

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.description,
    required this.trackCount,
  });
  final int id;
  final String name;
  final String description;
  final int trackCount;
}

class PlaylistDetail {
  PlaylistDetail({required this.playlist, required List<Track> tracks})
    : tracks = List.unmodifiable(tracks);
  final Playlist playlist;
  final List<Track> tracks;
}
