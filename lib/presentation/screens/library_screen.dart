import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../widgets/song_tile.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libraryState = ref.watch(libraryProvider);

    return libraryState.when(
      loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
      error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: Colors.white))),
      data: (lib) {
        if (!lib.hasPermission) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Permissão necessária', style: TextStyle(color: Colors.white)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.read(libraryProvider.notifier).loadLibrary(),
                  child: const Text('Conceder permissão'),
                ),
              ],
            ),
          );
        }
        if (lib.songs.isEmpty) {
          return const Center(child: Text('Nenhuma música encontrada', style: TextStyle(color: Colors.white)));
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${lib.songs.length} Músicas',
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.swap_vert, color: Colors.white70),
                        onPressed: () {},
                      ),
                      IconButton(
                        icon: const Icon(Icons.format_list_bulleted, color: Colors.white70),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2A2150),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      icon: const Icon(Icons.shuffle, color: Colors.orange),
                      label: const Text('Aleatório', style: TextStyle(fontSize: 16)),
                      onPressed: () {
                        if (lib.songs.isNotEmpty) {
                          ref.read(playerProvider.notifier).playSong(lib.songs.first, lib.songs); // Add shuffle logic later
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2A2150),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      icon: const Icon(Icons.play_arrow, color: Colors.orange),
                      label: const Text('Reproduzir', style: TextStyle(fontSize: 16)),
                      onPressed: () {
                        if (lib.songs.isNotEmpty) {
                          ref.read(playerProvider.notifier).playSong(lib.songs.first, lib.songs);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: lib.songs.length,
                itemBuilder: (context, index) => SongTile(
                  song: lib.songs[index],
                  onTap: () {
                    ref.read(playerProvider.notifier).playSong(
                          lib.songs[index],
                          lib.songs,
                        );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
