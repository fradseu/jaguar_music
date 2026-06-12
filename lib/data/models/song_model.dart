class SongModel {
  final int id;
  final String title;
  final String? artist;
  final int? artistId;
  final String? album;
  final int? albumId;
  final String? albumArtPath;
  final int duration;
  final String uri;
  final String data;
  final String? genre;
  final int? trackNumber;
  final int? year;

  SongModel({
    required this.id,
    required this.title,
    this.artist,
    this.artistId,
    this.album,
    this.albumId,
    this.albumArtPath,
    required this.duration,
    required this.uri,
    required this.data,
    this.genre,
    this.trackNumber,
    this.year,
  });

  Duration get durationDuration => Duration(milliseconds: duration);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'artistId': artistId,
        'album': album,
        'albumId': albumId,
        'albumArtPath': albumArtPath,
        'duration': duration,
        'uri': uri,
        'data': data,
        'genre': genre,
        'trackNumber': trackNumber,
        'year': year,
      };

  factory SongModel.fromJson(Map<String, dynamic> json) => SongModel(
        id: json['id'] as int,
        title: json['title'] as String,
        artist: json['artist'] as String?,
        artistId: json['artistId'] as int?,
        album: json['album'] as String?,
        albumId: json['albumId'] as int?,
        albumArtPath: json['albumArtPath'] as String?,
        duration: json['duration'] as int,
        uri: json['uri'] as String,
        data: json['data'] as String,
        genre: json['genre'] as String?,
        trackNumber: json['trackNumber'] as int?,
        year: json['year'] as int?,
      );
}
