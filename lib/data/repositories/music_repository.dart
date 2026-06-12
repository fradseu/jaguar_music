import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query/on_audio_query.dart' hide SongModel, AlbumModel;
import 'package:permission_handler/permission_handler.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/song_model.dart';
import '../models/album_model.dart';

final musicRepositoryProvider = Provider<MusicRepository>((ref) {
  return MusicRepository();
});

class MusicRepository {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  Future<List<String>> getAllowedFolders() async {
    final box = await Hive.openBox('settings');
    final List<dynamic>? folders = box.get('allowedFolders');
    if (folders == null) {
      return [
        '/storage/emulated/0/Music/',
        '/storage/emulated/0/Download/',
      ];
    }
    return folders.cast<String>();
  }

  Future<void> addAllowedFolder(String folderPath) async {
    final folders = await getAllowedFolders();
    if (!folders.contains(folderPath)) {
      folders.add(folderPath);
      final box = await Hive.openBox('settings');
      await box.put('allowedFolders', folders);
    }
  }

  Future<bool> requestPermission() async {
    var audioStatus = await Permission.audio.status;
    var storageStatus = await Permission.storage.status;

    if (audioStatus.isGranted || storageStatus.isGranted) {
      return true;
    }

    audioStatus = await Permission.audio.request();
    storageStatus = await Permission.storage.request();

    if (audioStatus.isGranted || storageStatus.isGranted) {
      return true;
    }

    if (audioStatus.isPermanentlyDenied || storageStatus.isPermanentlyDenied) {
      await openAppSettings();
    }

    return false;
  }

  Future<List<SongModel>> getAllSongs() async {
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final allowed = await getAllowedFolders();

    return songs
        .where((s) => s.uri != null && allowed.any((folder) => s.data.startsWith(folder)))
        .map((s) => SongModel(
              id: s.id,
              title: s.title,
              artist: s.artist,
              artistId: s.artistId,
              album: s.album,
              albumId: s.albumId,
              albumArtPath: null,
              duration: s.duration ?? 0,
              uri: s.uri!,
              data: s.data,
              genre: s.genre,
              trackNumber: s.track,
              year: null,
            ))
        .toList();
  }

  Future<Uint8List?> getAlbumArt(int albumId) async {
    try {
      return await _audioQuery.queryArtwork(
        albumId,
        ArtworkType.ALBUM,
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<AlbumModel>> getAllAlbums() async {
    final albums = await _audioQuery.queryAlbums(
      sortType: AlbumSortType.ALBUM,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final result = <AlbumModel>[];
    for (final a in albums) {
      final songs = await getSongsByAlbumId(a.id);
      result.add(AlbumModel(
        id: a.id,
        title: a.album,
        artist: a.artist,
        artistId: null,
        albumArtPath: null,
        year: null,
        songs: songs,
      ));
    }
    return result;
  }

  Future<List<SongModel>> getSongsByAlbumId(int albumId) async {
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final allowed = await getAllowedFolders();

    return songs
        .where((s) => s.albumId == albumId && s.uri != null && allowed.any((folder) => s.data.startsWith(folder)))
        .map((s) => SongModel(
              id: s.id,
              title: s.title,
              artist: s.artist,
              artistId: s.artistId,
              album: s.album,
              albumId: s.albumId,
              albumArtPath: null,
              duration: s.duration ?? 0,
              uri: s.uri!,
              data: s.data,
              genre: s.genre,
              trackNumber: s.track,
              year: null,
            ))
        .toList();
  }

  Future<List<SongModel>> getSongsByArtistId(int artistId) async {
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final allowed = await getAllowedFolders();

    return songs
        .where((s) => s.artistId == artistId && s.uri != null && allowed.any((folder) => s.data.startsWith(folder)))
        .map((s) => SongModel(
              id: s.id,
              title: s.title,
              artist: s.artist,
              artistId: s.artistId,
              album: s.album,
              albumId: s.albumId,
              albumArtPath: null,
              duration: s.duration ?? 0,
              uri: s.uri!,
              data: s.data,
              genre: s.genre,
              trackNumber: s.track,
              year: null,
            ))
        .toList();
  }

  Future<List<SongModel>> searchSongs(String query) async {
    final songs = await getAllSongs();
    return songs.where((s) {
      final q = query.toLowerCase();
      return s.title.toLowerCase().contains(q) ||
          (s.artist?.toLowerCase().contains(q) ?? false) ||
          (s.album?.toLowerCase().contains(q) ?? false);
    }).toList();
  }
}
