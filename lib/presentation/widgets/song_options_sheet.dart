import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/favorites_notifier.dart';
import '../../domain/notifiers/playlist_notifier.dart';
import 'cached_artwork.dart';

Future<void> showSongOptions(BuildContext context, SongModel song) {
  return showModalBottomSheet(
    context: context,
    builder: (_) => _SongOptionsSheet(song: song),
  );
}

class _SongOptionsSheet extends ConsumerWidget {
  final SongModel song;

  const _SongOptionsSheet({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(favoritesProvider.select((f) => f.contains(song.id)));

    return SafeArea(
      child: Padding(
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
              onTap: () async {
                Navigator.pop(context);
                await _pickPlaylist(context, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Local do arquivo'),
              subtitle: Text(
                song.data,
                style: const TextStyle(color: AppColors.textTertiary, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPlaylist(BuildContext context, WidgetRef ref) async {
    final playlists = ref.read(playlistProvider).valueOrNull ?? const [];
    if (playlists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crie uma playlist primeiro na aba Playlists.')),
      );
      return;
    }
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final p in playlists)
              ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: Text(p.name),
                subtitle: Text('${p.songCount} músicas'),
                onTap: () {
                  if (!p.songIds.contains(song.id)) {
                    ref.read(playlistProvider.notifier).addSongToPlaylist(p.id, song.id);
                  }
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Adicionada em "${p.name}"')),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
