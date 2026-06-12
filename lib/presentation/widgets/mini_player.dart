import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/notifiers/player_notifier.dart';
import 'cached_artwork.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(playerProvider);
    final song = playerState.valueOrNull?.currentSong;
    final isPlaying = playerState.valueOrNull?.isPlaying ?? false;

    if (song == null) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/now-playing'),
      child: Container(
        height: 68,
        decoration: const BoxDecoration(
          color: Color(0xFF432C7A), // matching purple tint for mini player
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              CachedArtwork(
                albumId: song.albumId,
                width: 48,
                height: 48,
                borderRadius: 24, // circular album art in mini player
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '<${song.artist ?? 'unknown'}> - ${song.album ?? 'Download'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white24,
                ),
                child: IconButton(
                  icon: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    ref.read(playerProvider.notifier).togglePlayPause();
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.playlist_play, color: Colors.white),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
