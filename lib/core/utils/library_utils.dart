import '../../data/models/album_model.dart';
import '../../data/models/folder_model.dart';
import '../../data/models/song_model.dart';

/// Funções puras da biblioteca (fáceis de testar).
class LibraryUtils {
  LibraryUtils._();

  /// Remove músicas de pastas excluídas e áudios curtos demais (toques, áudios de WhatsApp...).
  static List<SongModel> filterSongs(
    List<SongModel> songs, {
    required Set<String> excludedFolders,
    required int minDurationSeconds,
  }) {
    final minMs = minDurationSeconds * 1000;
    return songs
        .where((s) => s.duration >= minMs)
        .where((s) => !isExcluded(s.folder, excludedFolders))
        .toList();
  }

  /// Uma pasta é excluída se ela ou alguma pasta-pai estiver na lista.
  static bool isExcluded(String folder, Set<String> excluded) {
    for (final e in excluded) {
      if (folder == e || folder.startsWith('$e/')) return true;
    }
    return false;
  }

  static List<FolderModel> groupFolders(
    List<SongModel> allSongs, {
    required Set<String> excludedFolders,
    required int minDurationSeconds,
  }) {
    final minMs = minDurationSeconds * 1000;
    final counts = <String, int>{};
    for (final s in allSongs) {
      if (s.duration < minMs) continue;
      counts.update(s.folder, (v) => v + 1, ifAbsent: () => 1);
    }
    final folders = counts.entries
        .map((e) => FolderModel(
              path: e.key,
              songCount: e.value,
              included: !isExcluded(e.key, excludedFolders),
            ))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return folders;
  }

  static List<AlbumModel> groupAlbums(List<SongModel> songs) {
    final map = <int, List<SongModel>>{};
    for (final s in songs) {
      if (s.albumId == null) continue;
      map.putIfAbsent(s.albumId!, () => []).add(s);
    }
    final albums = map.entries.map((e) {
      final list = [...e.value]
        ..sort((a, b) => (a.trackNumber ?? 0).compareTo(b.trackNumber ?? 0));
      final first = list.first;
      return AlbumModel(
        id: e.key,
        title: (first.album == null || first.album!.isEmpty) ? 'Sem álbum' : first.album!,
        artist: first.artist,
        artistId: first.artistId,
        year: first.year,
        songs: list,
      );
    }).toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return albums;
  }

  /// Busca sem acento e sem diferenciar maiúsculas, em título, artista, álbum e nome do arquivo.
  static List<SongModel> search(List<SongModel> songs, String query) {
    final q = normalize(query.trim());
    if (q.isEmpty) return songs;
    final terms = q.split(RegExp(r'\s+'));
    return songs.where((s) {
      final haystack = normalize(
        '${s.title} ${s.artist ?? ''} ${s.album ?? ''} ${s.data.split('/').last}',
      );
      return terms.every(haystack.contains);
    }).toList();
  }

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };

  static String normalize(String input) {
    final lower = input.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_accents[ch] ?? ch);
    }
    return buffer.toString();
  }
}

/// Regras para mover músicas entre pastas (MediaStore só aceita estas raízes para áudio).
class FolderUtils {
  FolderUtils._();

  static const storageRoot = '/storage/emulated/0';
  static const audioRoots = [
    'Music',
    'Podcasts',
    'Audiobooks',
    'Ringtones',
    'Notifications',
    'Alarms',
    'Recordings',
  ];

  /// /storage/emulated/0/Music/Rock -> "Music/Rock/" (null se fora do armazenamento interno).
  static String? toRelativePath(String absoluteFolder) {
    if (!absoluteFolder.startsWith('$storageRoot/')) return null;
    final rel = absoluteFolder.substring(storageRoot.length + 1);
    return rel.endsWith('/') ? rel : '$rel/';
  }

  /// Pastas aceitas como destino ao mover (raiz de áudio padrão do Android).
  static bool isValidDestination(String absoluteFolder) {
    final rel = toRelativePath(absoluteFolder);
    if (rel == null) return false;
    return audioRoots.contains(rel.split('/').first);
  }

  /// Nome digitado pelo usuário -> caminho dentro de Music.
  static String newFolderUnderMusic(String name) {
    final clean = name.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return 'Music/$clean/';
  }
}
