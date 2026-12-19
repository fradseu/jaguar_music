import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../../domain/notifiers/playlist_notifier.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_actions.dart';
import '../widgets/song_tile.dart';

/// Playlist: arrastar pela alça para reordenar, deslizar para remover,
/// renomear pelo lápis no topo.
class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlist = ref
        .watch(playlistProvider)
        .valueOrNull
        ?.where((p) => p.id == playlistId)
        .firstOrNull;
    final library = ref.watch(libraryProvider).valueOrNull?.songs ?? const <SongModel>[];
    final byId = {for (final s in library) s.id: s};
    final songs = [for (final id in playlist?.songIds ?? const <int>[]) ?byId[id]];
    final player = ref.read(playerProvider.notifier);
    final playlists = ref.read(playlistProvider.notifier);

    if (playlist == null) {
      return const GradientScaffold(body: Center(child: Text('Playlist não encontrada')));
    }

    return GradientScaffold(
      appBar: AppBar(
        title: Text(playlist.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Renomear playlist',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () async {
              final name = await promptText(
                context,
                title: 'Renomear playlist',
                initial: playlist.name,
                confirm: 'Salvar',
              );
              if (name != null && name.isNotEmpty) {
                await playlists.renamePlaylist(playlistId, name);
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          if (songs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Playlist vazia.\nNo menu de uma música (⋮), toque em "Adicionar à playlist".',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${songs.length} músicas • segure ≡ para arrastar, deslize para remover',
                          style: const TextStyle(color: AppColors.textTertiary, fontSize: 12.5),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Aleatório',
                        icon: const Icon(Icons.shuffle_rounded, color: AppColors.primary),
                        onPressed: () => player.playAll(songs, shuffle: true),
                      ),
                      IconButton.filled(
                        tooltip: 'Reproduzir',
                        style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                        icon: const Icon(Icons.play_arrow_rounded, color: Colors.black),
                        onPressed: () => player.playAll(songs),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(bottom: 120),
                    itemCount: songs.length,
                    proxyDecorator: (child, _, _) => Material(
                      color: AppColors.surfaceLight,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(18),
                      child: child,
                    ),
                    onReorderItem: (oldIndex, newIndex) => playlists.reorder(
                      playlistId,
                      songs.map((s) => s.id).toList(),
                      oldIndex,
                      newIndex,
                    ),
                    itemBuilder: (_, i) {
                      final song = songs[i];
                      return Dismissible(
                        key: ValueKey('pl-${song.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 28),
                          color: AppColors.error.withValues(alpha: 0.25),
                          child: const Icon(Icons.playlist_remove_rounded, color: AppColors.error),
                        ),
                        onDismissed: (_) {
                          playlists.removeSongFromPlaylist(playlistId, song.id);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(
                              content: Text('"${song.title}" removida da playlist'),
                              action: SnackBarAction(
                                label: 'Desfazer',
                                onPressed: () async {
                                  final ids = songs.map((s) => s.id).toList();
                                  await playlists.addSongsToPlaylist(playlistId, [song.id]);
                                  // Devolve para a posição original.
                                  await playlists.reorder(
                                    playlistId,
                                    [...ids.where((id) => id != song.id), song.id],
                                    ids.length - 1,
                                    i,
                                  );
                                },
                              ),
                            ));
                        },
                        child: SongTile(
                          song: song,
                          onTap: () => player.playSong(song, songs),
                          trailing: ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Icon(Icons.drag_handle_rounded, color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          const Align(alignment: Alignment.bottomCenter, child: SafeArea(child: MiniPlayer())),
        ],
      ),
    );
  }
}
