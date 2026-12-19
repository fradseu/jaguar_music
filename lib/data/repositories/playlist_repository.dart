import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/playlist_model.dart';
import '../../core/constants/app_constants.dart';

class PlaylistRepository {
  Box<String>? _box;

  Future<Box<String>> get _playlistBox async {
    _box ??= await Hive.openBox<String>(AppConstants.playlistBoxName);
    return _box!;
  }

  Future<List<PlaylistModel>> getAllPlaylists() async {
    final box = await _playlistBox;
    return box.values
        .map((json) => PlaylistModel.fromJson(jsonDecode(json)))
        .toList();
  }

  Future<void> savePlaylist(PlaylistModel playlist) async {
    final box = await _playlistBox;
    await box.put(playlist.id, jsonEncode(playlist.toJson()));
  }

  Future<void> deletePlaylist(String id) async {
    final box = await _playlistBox;
    await box.delete(id);
  }

  Future<void> addSongToPlaylist(String playlistId, int songId) async {
    final box = await _playlistBox;
    final json = box.get(playlistId);
    if (json == null) return;

    final playlist = PlaylistModel.fromJson(jsonDecode(json));
    final updated = playlist.copyWith(songIds: [...playlist.songIds, songId]);
    await box.put(playlistId, jsonEncode(updated.toJson()));
  }

  Future<void> removeSongFromPlaylist(String playlistId, int songId) async {
    final box = await _playlistBox;
    final json = box.get(playlistId);
    if (json == null) return;

    final playlist = PlaylistModel.fromJson(jsonDecode(json));
    final updated = playlist.copyWith(
      songIds: playlist.songIds.where((id) => id != songId).toList(),
    );
    await box.put(playlistId, jsonEncode(updated.toJson()));
  }

  Future<PlaylistModel?> _get(String id) async {
    final json = (await _playlistBox).get(id);
    return json == null ? null : PlaylistModel.fromJson(jsonDecode(json));
  }

  Future<void> addSongsToPlaylist(String playlistId, List<int> songIds) async {
    final playlist = await _get(playlistId);
    if (playlist == null) return;
    final ids = [...playlist.songIds];
    for (final id in songIds) {
      if (!ids.contains(id)) ids.add(id);
    }
    await savePlaylist(playlist.copyWith(songIds: ids));
  }

  Future<void> setSongOrder(String playlistId, List<int> songIds) async {
    final playlist = await _get(playlistId);
    if (playlist == null) return;
    await savePlaylist(playlist.copyWith(songIds: songIds));
  }

  Future<void> renamePlaylist(String playlistId, String name) async {
    final playlist = await _get(playlistId);
    if (playlist == null) return;
    await savePlaylist(playlist.copyWith(name: name));
  }
}
