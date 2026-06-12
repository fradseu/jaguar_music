import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/playlist_model.dart';
import '../../domain/notifiers/playlist_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../widgets/song_tile.dart';
import 'create_playlist_dialog.dart';

class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsState = ref.watch(playlistProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateDialog(context, ref),
          ),
        ],
      ),
      body: playlistsState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (playlists) {
          if (playlists.isEmpty) {
            return const Center(child: Text('Nenhuma playlist criada'));
          }
          return ListView.builder(
            itemCount: playlists.length,
            itemBuilder: (context, index) =>
                _PlaylistTile(playlist: playlists[index]),
          );
        },
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => const CreatePlaylistDialog(),
    );
  }
}

class _PlaylistTile extends ConsumerWidget {
  final PlaylistModel playlist;

  const _PlaylistTile({required this.playlist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary.withAlpha(30),
          child: const Icon(Icons.playlist_play, color: Colors.white),
        ),
        title: Text(playlist.name),
        subtitle: Text(
          '${playlist.songCount} músicas',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            ref.read(playlistProvider.notifier).deletePlaylist(playlist.id);
          },
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _PlaylistDetailScreen(playlist: playlist),
            ),
          );
        },
      ),
    );
  }
}

class _PlaylistDetailScreen extends ConsumerWidget {
  final PlaylistModel playlist;

  const _PlaylistDetailScreen({required this.playlist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libraryState = ref.watch(libraryProvider);
    final songs = libraryState.valueOrNull?.songs
            .where((s) => playlist.songIds.contains(s.id))
            .toList() ??
        [];

    return Scaffold(
      appBar: AppBar(title: Text(playlist.name)),
      body: songs.isEmpty
          ? const Center(child: Text('Playlist vazia'))
          : ListView.builder(
              itemCount: songs.length,
              itemBuilder: (context, index) => SongTile(
                song: songs[index],
                onTap: () {
                  ref.read(playerProvider.notifier).playSong(songs[index], songs);
                },
              ),
            ),
    );
  }
}
