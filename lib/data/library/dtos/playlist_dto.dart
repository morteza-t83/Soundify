import '../../catalog/dtos/track_dto.dart';

class PlaylistDto {
  PlaylistDto.fromJson(Object? json, {bool detail = false}) {
    if (json is! Map<String, dynamic> ||
        json['id'] is! int ||
        json['name'] is! String ||
        json['description'] is! String ||
        json['track_count'] is! int ||
        (json['track_count'] as int) < 0 ||
        (detail && json['tracks'] is! List)) {
      throw const FormatException('Invalid playlist');
    }
    id = json['id'] as int;
    name = json['name'] as String;
    description = json['description'] as String;
    trackCount = json['track_count'] as int;
    tracks = detail
        ? (json['tracks'] as List).map(TrackDto.fromJson).toList()
        : const [];
  }
  late final int id;
  late final String name;
  late final String description;
  late final int trackCount;
  late final List<TrackDto> tracks;
}
