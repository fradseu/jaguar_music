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
  final int? dateAdded;
  final int? size;

  const SongModel({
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
    this.dateAdded,
    this.size,
  });

  Duration get durationDuration => Duration(milliseconds: duration);

  /// Pasta onde o arquivo está, ex.: /storage/emulated/0/Music
  String get folder {
    final i = data.lastIndexOf('/');
    return i > 0 ? data.substring(0, i) : data;
  }

  String get displayArtist =>
      (artist == null || artist!.trim().isEmpty) ? 'Artista desconhecido' : artist!;

  factory SongModel.fromMap(Map<dynamic, dynamic> m) => SongModel(
        id: (m['id'] as num).toInt(),
        title: (m['title'] as String?) ?? 'Sem título',
        artist: m['artist'] as String?,
        artistId: (m['artistId'] as num?)?.toInt(),
        album: m['album'] as String?,
        albumId: (m['albumId'] as num?)?.toInt(),
        duration: (m['duration'] as num?)?.toInt() ?? 0,
        uri: m['uri'] as String,
        data: m['data'] as String,
        trackNumber: (m['trackNumber'] as num?)?.toInt(),
        year: (m['year'] as num?)?.toInt(),
        dateAdded: (m['dateAdded'] as num?)?.toInt(),
        size: (m['size'] as num?)?.toInt(),
      );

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
        'dateAdded': dateAdded,
        'size': size,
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
        dateAdded: json['dateAdded'] as int?,
        size: json['size'] as int?,
      );

  @override
  bool operator ==(Object other) => other is SongModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
