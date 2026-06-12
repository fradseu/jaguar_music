import 'song_model.dart';

class AlbumModel {
  final int id;
  final String title;
  final String? artist;
  final int? artistId;
  final String? albumArtPath;
  final int? year;
  final List<SongModel> songs;

  AlbumModel({
    required this.id,
    required this.title,
    this.artist,
    this.artistId,
    this.albumArtPath,
    this.year,
    this.songs = const [],
  });

  int get songCount => songs.length;

  String get durationFormatted {
    final total = songs.fold<int>(0, (sum, s) => sum + s.duration);
    final d = Duration(milliseconds: total);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}min';
    return '${m}min';
  }
}
