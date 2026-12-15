import 'package:flutter/services.dart';

import '../models/song_model.dart';

/// Ponte com o MediaStore do Android (ver MediaStoreHandler.kt).
class MediaStoreSource {
  static const _channel = MethodChannel('jaguar_music/media');

  Future<List<SongModel>> querySongs() async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('querySongs');
    return (raw ?? const []).map(SongModel.fromMap).toList();
  }

  Future<Uint8List?> getArtwork(int songId, {int size = 300}) async {
    try {
      return await _channel.invokeMethod<Uint8List>(
        'getArtwork',
        {'id': songId, 'size': size},
      );
    } on PlatformException {
      return null;
    }
  }

  /// Pede ao Android para indexar arquivos de áudio dessas pastas.
  Future<int> scanPaths(List<String> paths) async {
    final count = await _channel.invokeMethod<int>('scanPaths', {'paths': paths});
    return count ?? 0;
  }
}
