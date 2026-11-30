class TrackDto {
  TrackDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic> ||
        ![
          'id',
          'title',
          'artist',
          'album',
          'cover_url',
          'stream_url',
        ].every((key) => json[key] is String) ||
        json['duration'] is! int ||
        (json['duration'] as int) < 0 ||
        (json['is_favorite'] != null && json['is_favorite'] is! bool)) {
      throw const FormatException('Invalid track');
    }
    id = json['id'] as String;
    title = json['title'] as String;
    artist = json['artist'] as String;
    album = json['album'] as String;
    coverUrl = json['cover_url'] as String;
    durationSeconds = json['duration'] as int;
    streamUrl = json['stream_url'] as String;
    isFavorite = json['is_favorite'] as bool? ?? false;
  }
  late final String id;
  late final String title;
  late final String artist;
  late final String album;
  late final String coverUrl;
  late final int durationSeconds;
  late final String streamUrl;
  late final bool isFavorite;
}
