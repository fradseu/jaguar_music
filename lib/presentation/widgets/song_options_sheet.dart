import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/favorites_notifier.dart';
import 'cached_artwork.dart';
import 'song_actions.dart';

Future<void> showSongOptions(BuildContext context, SongModel song) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SongOptionsSheet(song: song, parentContext: context),
  );
}

class _SongOptionsSheet extends ConsumerWidget {
  final SongModel song;

  /// Contexto da tela de origem: as ações abrem diálogos depois que a folha fecha.
  final BuildContext parentContext;

  const _SongOptionsSheet({required this.song, required this.parentContext});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(favoritesProvider.select((f) => f.contains(song.id)));

    final container = ProviderScope.containerOf(context, listen: false);

    void then(Future<void> Function(BuildContext) action) {
      Navigator.pop(context);
      if (parentContext.mounted) action(parentContext);
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CachedArtwork(songId: song.id, width: 52, height: 52),
              title: Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(song.displayArtist,
                  style: const TextStyle(color: AppColors.textTertiary)),
            ),
            const Divider(color: AppColors.glassBorder),
            ListTile(
              leading: Icon(
                isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: AppColors.accent,
              ),
              title: Text(isFavorite ? 'Remover dos favoritos' : 'Adicionar aos favoritos'),
              onTap: () {
                ref.read(favoritesProvider.notifier).toggle(song.id);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_rounded),
              title: const Text('Adicionar à playlist'),
              onTap: () => then((c) => SongActions.addToPlaylist(c, container, [song])),
            ),
            const Divider(color: AppColors.glassBorder),
            ListTile(
              leading: const Icon(Icons.drive_file_rename_outline_rounded),
              title: const Text('Renomear arquivo'),
              onTap: () => then((c) => SongActions.rename(c, container, song)),
            ),
            ListTile(
              leading: const Icon(Icons.drive_file_move_rounded),
              title: const Text('Mover para pasta'),
              subtitle: Text(
                song.folder.replaceFirst(RegExp(r'^/storage/emulated/0'), 'Armazenamento'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textTertiary, fontSize: 12),
              ),
              onTap: () => then((c) => SongActions.move(c, container, [song])),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: const Text('Excluir do aparelho', style: TextStyle(color: AppColors.error)),
              onTap: () => then((c) => SongActions.delete(c, container, [song])),
            ),
          ],
        ),
      ),
    );
  }
}
