import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/song_model.dart';
import '../sources/file_ops_source.dart';
import '../sources/media_store_source.dart';

final musicRepositoryProvider = Provider<MusicRepository>((ref) {
  return MusicRepository(MediaStoreSource(), FileOpsSource());
});

class MusicRepository {
  MusicRepository(this._source, this._files);

  final MediaStoreSource _source;
  final FileOpsSource _files;

  static const _settingsBox = 'settings';
  static const _excludedKey = 'excludedFolders';
  static const _minDurationKey = 'minDurationSeconds';

  /// Pastas padrão que o "Escanear" força o Android a indexar.
  static const defaultScanRoots = [
    '/storage/emulated/0/Music',
    '/storage/emulated/0/Download',
  ];

  Future<Box> get _box => Hive.openBox(_settingsBox);

  Future<Set<String>> getExcludedFolders() async {
    final List<dynamic>? list = (await _box).get(_excludedKey);
    return (list ?? const []).cast<String>().toSet();
  }

  Future<void> setFolderIncluded(String folder, bool included) async {
    final excluded = await getExcludedFolders();
    included ? excluded.remove(folder) : excluded.add(folder);
    await (await _box).put(_excludedKey, excluded.toList());
  }

  Future<int> getMinDurationSeconds() async =>
      (await _box).get(_minDurationKey, defaultValue: 30) as int;

  Future<void> setMinDurationSeconds(int seconds) async =>
      (await _box).put(_minDurationKey, seconds);

  Future<bool> hasPermission() async =>
      await Permission.audio.isGranted || await Permission.storage.isGranted;

  Future<bool> requestPermission() async {
    if (await hasPermission()) return true;

    // Android 13+ usa READ_MEDIA_AUDIO; versões antigas usam storage.
    final statuses = await [Permission.audio, Permission.storage].request();
    if (statuses.values.any((s) => s.isGranted)) {
      await Permission.notification.request();
      return true;
    }
    if (statuses.values.any((s) => s.isPermanentlyDenied)) {
      await openAppSettings();
    }
    return false;
  }

  /// Todas as músicas indexadas pelo Android, sem filtros.
  Future<List<SongModel>> queryAllSongs() => _source.querySongs();

  Future<int> scanFolders(List<String> folders) => _source.scanPaths(folders);

  /// Até o Android 9 é preciso a permissão de escrita; no 10+ o sistema pede confirmação.
  Future<void> _ensureWritePermission() async {
    if (!await Permission.storage.isGranted) await Permission.storage.request();
  }

  Future<bool> deleteSongs(List<int> ids) async {
    await _ensureWritePermission();
    return _files.delete(ids);
  }

  Future<bool> renameSong(int id, String newName) async {
    await _ensureWritePermission();
    return _files.rename(id, newName);
  }

  Future<bool> moveSongs(List<int> ids, String relativePath) async {
    await _ensureWritePermission();
    return _files.move(ids, relativePath);
  }

  Future<Uint8List?> getArtwork(int songId, {int size = 300}) =>
      _source.getArtwork(songId, size: size);
}
