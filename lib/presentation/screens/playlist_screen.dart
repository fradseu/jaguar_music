import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../../domain/notifiers/playlist_notifier.dart';
import 'create_playlist_dialog.dart';
import 'song_collection_screen.dart';

/// Aba "Playlists".
class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsState = ref.watch(playlistProvider);

    return playlistsState.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (playlists) => ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            leading: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.add_rounded, color: Colors.black, size: 30),
            ),
            title: const Text('Nova playlist', style: TextStyle(fontWeight: FontWeight.w700)),
            onTap: () => showDialog(context: context, builder: (_) => const CreatePlaylistDialog()),
          ),
          if (playlists.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Nenhuma playlist criada ainda.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          for (final p in playlists)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              leading: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.glass,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.queue_music_rounded, color: AppColors.primary),
              ),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${p.songCount} músicas',
                  style: const TextStyle(color: AppColors.textTertiary)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textTertiary),
                onPressed: () => _confirmDelete(context, ref, p.id, p.name),
              ),
              onTap: () {
                final songs = ref.read(libraryProvider).valueOrNull?.songs ?? const [];
                final byId = {for (final s in songs) s.id: s};
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SongCollectionScreen(
                    title: p.name,
                    subtitle: 'Playlist',
                    songs: [for (final id in p.songIds) ?byId[id]],
                  ),
                ));
              },
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir playlist?'),
        content: Text('"$name" será removida. As músicas continuam no aparelho.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok == true) await ref.read(playlistProvider.notifier).deletePlaylist(id);
  }
}
