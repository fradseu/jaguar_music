class FolderModel {
  final String path;
  final int songCount;
  final bool included;

  const FolderModel({
    required this.path,
    required this.songCount,
    required this.included,
  });

  String get name {
    final i = path.lastIndexOf('/');
    return i >= 0 && i < path.length - 1 ? path.substring(i + 1) : path;
  }

  /// Caminho amigável: /storage/emulated/0/Music -> Armazenamento/Music
  String get displayPath =>
      path.replaceFirst(RegExp(r'^/storage/emulated/0'), 'Armazenamento');
}
