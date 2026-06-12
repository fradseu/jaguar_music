import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/song_model.dart';
import '../../data/models/album_model.dart';
import '../../data/repositories/music_repository.dart';

final libraryProvider =
    StateNotifierProvider<LibraryNotifier, AsyncValue<LibraryState>>((ref) {
  final repo = ref.watch(musicRepositoryProvider);
  return LibraryNotifier(repo);
});

class LibraryNotifier extends StateNotifier<AsyncValue<LibraryState>> {
  final MusicRepository _repository;

  LibraryNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadLibrary();
  }

  Future<void> loadLibrary() async {
    state = const AsyncValue.loading();
    try {
      final hasPermission = await _repository.requestPermission();
      if (!hasPermission) {
        state = AsyncValue.data(LibraryState(hasPermission: false));
        return;
      }

      final songs = await _repository.getAllSongs();
      final albums = await _repository.getAllAlbums();

      state = AsyncValue.data(LibraryState(
        songs: songs,
        albums: albums,
        hasPermission: true,
        isLoading: false,
      ));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<List<SongModel>> search(String query) async {
    if (query.isEmpty) {
      final currentState = state.valueOrNull;
      if (currentState != null) {
        return currentState.songs;
      }
      return [];
    }
    return _repository.searchSongs(query);
  }
}

class LibraryState {
  final List<SongModel> songs;
  final List<AlbumModel> albums;
  final bool hasPermission;
  final bool isLoading;

  LibraryState({
    this.songs = const [],
    this.albums = const [],
    this.hasPermission = false,
    this.isLoading = true,
  });
}
