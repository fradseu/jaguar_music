import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'music_repository.dart';

final artworkProvider = Provider<ArtworkRepository>((ref) {
  return ArtworkRepository(ref.watch(musicRepositoryProvider));
});

/// Capa da música (por id da música). Fica em cache enquanto houver widgets usando.
final songArtProvider = FutureProvider.family<Uint8List?, int>((ref, songId) {
  return ref.watch(artworkProvider).getArtwork(songId);
});

class ArtworkRepository {
  ArtworkRepository(this._musicRepository);

  final MusicRepository _musicRepository;
  static const _maxEntries = 200;
  final _cache = <int, Uint8List?>{};

  Future<Uint8List?> getArtwork(int songId) async {
    if (_cache.containsKey(songId)) {
      final value = _cache.remove(songId);
      _cache[songId] = value; // move para o fim (LRU simples)
      return value;
    }
    final data = await _musicRepository.getArtwork(songId);
    _cache[songId] = data;
    if (_cache.length > _maxEntries) _cache.remove(_cache.keys.first);
    return data;
  }
}
