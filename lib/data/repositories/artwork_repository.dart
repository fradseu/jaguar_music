import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'music_repository.dart';

final artworkProvider = Provider<ArtworkRepository>((ref) {
  final musicRepo = ref.watch(musicRepositoryProvider);
  return ArtworkRepository(musicRepo);
});

final albumArtProvider = FutureProvider.family<Uint8List?, int>((ref, albumId) {
  final repo = ref.watch(artworkProvider);
  return repo.getAlbumArt(albumId);
});

class ArtworkRepository {
  final MusicRepository _musicRepository;
  final Map<int, Uint8List?> _cache = {};

  ArtworkRepository(this._musicRepository);

  Future<Uint8List?> getAlbumArt(int albumId) async {
    if (_cache.containsKey(albumId)) return _cache[albumId];

    final data = await _musicRepository.getAlbumArt(albumId);
    _cache[albumId] = data;
    return data;
  }
}
