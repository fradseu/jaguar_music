import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/format_duration.dart';
import '../../data/repositories/artwork_repository.dart';
import '../../domain/notifiers/player_notifier.dart';

class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(playerProvider);
    final playerNotifier = ref.read(playerProvider.notifier);

    final song = playerState.valueOrNull?.currentSong;
    final isPlaying = playerState.valueOrNull?.isPlaying ?? false;
    final position = playerState.valueOrNull?.position ?? Duration.zero;
    final duration = playerState.valueOrNull?.duration ?? Duration.zero;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  Text(
                    'Tocando agora',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () {},
                  ),
                ],
              ),
              const Spacer(flex: 2),
              _AlbumArt(albumId: song?.albumId),
              const Spacer(),
              Text(
                song?.title ?? 'Nenhuma música',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                song?.artist ?? '',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                  activeTrackColor: Theme.of(context).colorScheme.primary,
                  inactiveTrackColor: Colors.grey[700],
                  thumbColor: Theme.of(context).colorScheme.primary,
                ),
                child: Slider(
                  value: duration.inMilliseconds > 0
                      ? position.inMilliseconds / duration.inMilliseconds
                      : 0.0,
                  onChanged: (value) {
                    final pos = Duration(
                      milliseconds: (value * duration.inMilliseconds).round(),
                    );
                    playerNotifier.seek(pos);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatDuration(position),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      formatDuration(duration),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    iconSize: 36,
                    icon: const Icon(Icons.skip_previous),
                    onPressed: playerNotifier.previous,
                  ),
                  const SizedBox(width: 24),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      iconSize: 48,
                      icon: Icon(
                        isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.black,
                      ),
                      onPressed: playerNotifier.togglePlayPause,
                    ),
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    iconSize: 36,
                    icon: const Icon(Icons.skip_next),
                    onPressed: playerNotifier.next,
                  ),
                ],
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumArt extends ConsumerWidget {
  final int? albumId;

  const _AlbumArt({this.albumId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (albumId == null) {
      return _placeholder;
    }

    final artAsync = ref.watch(albumArtProvider(albumId!));

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 300,
        height: 300,
        child: artAsync.when(
          data: (bytes) => bytes != null
              ? Image.memory(bytes, fit: BoxFit.cover)
              : _placeholder,
          loading: () => _placeholder,
          error: (_, _) => _placeholder,
        ),
      ),
    );
  }

  Widget get _placeholder => Container(
        width: 300,
        height: 300,
        color: Colors.grey[800],
        child: const Center(
          child: Icon(Icons.music_note, size: 80, color: Colors.white38),
        ),
      );
}
