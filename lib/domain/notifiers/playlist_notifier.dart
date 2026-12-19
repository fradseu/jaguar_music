import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/playlist_model.dart';
import '../../data/repositories/playlist_repository.dart';

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository();
});

final playlistProvider =
    StateNotifierProvider<PlaylistNotifier, AsyncValue<List<PlaylistModel>>>(
        (ref) {
  final repo = ref.watch(playlistRepositoryProvider);
  return PlaylistNotifier(repo);
});

class PlaylistNotifier extends StateNotifier<AsyncValue<List<PlaylistModel>>> {
  final PlaylistRepository _repository;

  PlaylistNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadPlaylists();
  }

  Future<void> loadPlaylists() async {
    state = const AsyncValue.loading();
    try {
      final playlists = await _repository.getAllPlaylists();
      state = AsyncValue.data(playlists);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Cria a playlist e devolve o id dela.
  Future<String> createPlaylist(String name, String? description) async {
    final playlist = PlaylistModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      description: description,
    );
    await _repository.savePlaylist(playlist);
    await loadPlaylists();
    return playlist.id;
  }

  Future<void> deletePlaylist(String id) async {
    await _repository.deletePlaylist(id);
    await loadPlaylists();
  }

  Future<void> addSongToPlaylist(String playlistId, int songId) async {
    await _repository.addSongToPlaylist(playlistId, songId);
    await loadPlaylists();
  }

  Future<void> removeSongFromPlaylist(String playlistId, int songId) async {
    await _repository.removeSongFromPlaylist(playlistId, songId);
    await loadPlaylists();
  }

  Future<void> addSongsToPlaylist(String playlistId, List<int> songIds) async {
    await _repository.addSongsToPlaylist(playlistId, songIds);
    await loadPlaylists();
  }

  Future<void> renamePlaylist(String playlistId, String name) async {
    await _repository.renamePlaylist(playlistId, name.trim());
    await loadPlaylists();
  }

  /// Arrastar e soltar: atualiza a tela na hora e salva em seguida.
  /// [visibleIds] são as músicas mostradas (as que ainda existem no aparelho).
  Future<void> reorder(
    String playlistId,
    List<int> visibleIds,
    int oldIndex,
    int newIndex,
  ) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final ids = reorderList(visibleIds, oldIndex, newIndex);
    state = AsyncValue.data([
      for (final p in current) p.id == playlistId ? p.copyWith(songIds: ids) : p,
    ]);
    await _repository.setSongOrder(playlistId, ids);
  }
}

/// Move o item de [oldIndex] para [newIndex], onde [newIndex] já é a posição
/// final depois de retirar o item (semântica do onReorderItem).
List<T> reorderList<T>(List<T> items, int oldIndex, int newIndex) {
  final list = [...items];
  final item = list.removeAt(oldIndex);
  list.insert(newIndex.clamp(0, list.length), item);
  return list;
}
