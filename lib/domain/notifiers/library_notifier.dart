import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/library_utils.dart';
import '../../data/models/album_model.dart';
import '../../data/models/folder_model.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/music_repository.dart';

final libraryProvider =
    StateNotifierProvider<LibraryNotifier, AsyncValue<LibraryState>>((ref) {
  return LibraryNotifier(ref.watch(musicRepositoryProvider));
});

enum SongSort { title, artist, recent, duration }

class LibraryNotifier extends StateNotifier<AsyncValue<LibraryState>> {
  LibraryNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadLibrary();
  }

  final MusicRepository _repository;
  List<SongModel> _allSongs = [];

  Future<void> loadLibrary({bool requestPermission = true}) async {
    if (state.valueOrNull == null) state = const AsyncValue.loading();
    try {
      final granted = requestPermission
          ? await _repository.requestPermission()
          : await _repository.hasPermission();
      if (!granted) {
        state = const AsyncValue.data(LibraryState(hasPermission: false));
        return;
      }
      _allSongs = await _repository.queryAllSongs();
      await _rebuild();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Força o Android a indexar as pastas e recarrega a biblioteca.
  Future<int> scan() async {
    final current = state.valueOrNull;
    final roots = {
      ...MusicRepository.defaultScanRoots,
      ...?current?.folders.map((f) => f.path),
    }.toList();
    final count = await _repository.scanFolders(roots);
    await loadLibrary(requestPermission: false);
    return count;
  }

  // ---------------------------------------------------------- arquivos

  Future<bool> deleteSongs(List<int> ids) => _afterFileOp(_repository.deleteSongs(ids));

  Future<bool> renameSong(int id, String newName) =>
      _afterFileOp(_repository.renameSong(id, newName));

  Future<bool> moveSongs(List<int> ids, String relativePath) =>
      _afterFileOp(_repository.moveSongs(ids, relativePath));

  Future<bool> _afterFileOp(Future<bool> op) async {
    final done = await op;
    if (done) {
      // O MediaStore leva um instante para refletir a mudança.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await loadLibrary(requestPermission: false);
    }
    return done;
  }

  Future<void> setFolderIncluded(String folder, bool included) async {
    await _repository.setFolderIncluded(folder, included);
    await _rebuild();
  }

  Future<void> setMinDuration(int seconds) async {
    await _repository.setMinDurationSeconds(seconds);
    await _rebuild();
  }

  void setSort(SongSort sort) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(
      sort: sort,
      songs: _sorted(current.songs, sort),
    ));
  }

  Future<void> _rebuild() async {
    final excluded = await _repository.getExcludedFolders();
    final minDuration = await _repository.getMinDurationSeconds();
    final sort = state.valueOrNull?.sort ?? SongSort.title;
    final songs = LibraryUtils.filterSongs(
      _allSongs,
      excludedFolders: excluded,
      minDurationSeconds: minDuration,
    );
    state = AsyncValue.data(LibraryState(
      hasPermission: true,
      songs: _sorted(songs, sort),
      albums: LibraryUtils.groupAlbums(songs),
      folders: LibraryUtils.groupFolders(
        _allSongs,
        excludedFolders: excluded,
        minDurationSeconds: minDuration,
      ),
      minDurationSeconds: minDuration,
      sort: sort,
    ));
  }

  static List<SongModel> _sorted(List<SongModel> songs, SongSort sort) {
    final list = List.of(songs);
    switch (sort) {
      case SongSort.title:
        list.sort((a, b) => LibraryUtils.normalize(a.title)
            .compareTo(LibraryUtils.normalize(b.title)));
      case SongSort.artist:
        list.sort((a, b) => LibraryUtils.normalize(a.displayArtist)
            .compareTo(LibraryUtils.normalize(b.displayArtist)));
      case SongSort.recent:
        list.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
      case SongSort.duration:
        list.sort((a, b) => b.duration.compareTo(a.duration));
    }
    return list;
  }
}

class LibraryState {
  final List<SongModel> songs;
  final List<AlbumModel> albums;
  final List<FolderModel> folders;
  final bool hasPermission;
  final int minDurationSeconds;
  final SongSort sort;

  const LibraryState({
    this.songs = const [],
    this.albums = const [],
    this.folders = const [],
    this.hasPermission = false,
    this.minDurationSeconds = 30,
    this.sort = SongSort.title,
  });

  LibraryState copyWith({List<SongModel>? songs, SongSort? sort}) => LibraryState(
        songs: songs ?? this.songs,
        albums: albums,
        folders: folders,
        hasPermission: hasPermission,
        minDurationSeconds: minDurationSeconds,
        sort: sort ?? this.sort,
      );

  List<SongModel> songsInFolder(String folder) =>
      songs.where((s) => s.folder == folder).toList();
}
