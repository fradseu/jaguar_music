import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/song_model.dart';
import '../../data/repositories/favorites_repository.dart';
import 'library_notifier.dart';

final favoritesRepositoryProvider = Provider((ref) => FavoritesRepository());

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, Set<int>>((ref) {
  return FavoritesNotifier(ref.watch(favoritesRepositoryProvider));
});

/// Músicas favoritas que existem na biblioteca atual.
final favoriteSongsProvider = Provider<List<SongModel>>((ref) {
  final ids = ref.watch(favoritesProvider);
  final songs = ref.watch(libraryProvider).valueOrNull?.songs ?? const [];
  return songs.where((s) => ids.contains(s.id)).toList();
});

class FavoritesNotifier extends StateNotifier<Set<int>> {
  FavoritesNotifier(this._repository) : super(const {}) {
    _load();
  }

  final FavoritesRepository _repository;

  Future<void> _load() async => state = await _repository.load();

  bool isFavorite(int songId) => state.contains(songId);

  Future<void> toggle(int songId) async {
    if (state.contains(songId)) {
      state = {...state}..remove(songId);
      await _repository.remove(songId);
    } else {
      state = {...state, songId};
      await _repository.add(songId);
    }
  }
}
