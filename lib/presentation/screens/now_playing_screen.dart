import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format_duration.dart';
import '../../data/repositories/artwork_repository.dart';
import '../../domain/notifiers/favorites_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../widgets/cached_artwork.dart';
import '../widgets/song_options_sheet.dart';
import 'queue_sheet.dart';

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, _, _) => const NowPlayingScreen(),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
          child: child,
        );
      },
    ));
  }

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerProvider);
    final player = ref.read(playerProvider.notifier);
    final song = state.currentSong;
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = state.duration;
    final isFavorite =
        song != null && ref.watch(favoritesProvider.select((f) => f.contains(song.id)));
    final art = song == null ? null : ref.watch(songArtProvider(song.id)).valueOrNull;
    final colors = AppColors.gradientFor(song?.id ?? 0);

    final maxMs = duration.inMilliseconds.toDouble();
    final sliderValue =
        _dragValue ?? (maxMs > 0 ? position.inMilliseconds.clamp(0, maxMs).toDouble() : 0.0);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fundo: capa desfocada ou gradiente da música.
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [...colors.map((c) => c.withValues(alpha: 0.85)), AppColors.background],
                begin: Alignment.topLeft,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          if (art != null)
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Image.memory(art, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x33000000), Color(0xCC0D0A1C)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Expanded(
                        child: Text(
                          'Tocando agora',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.3),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_vert_rounded),
                        onPressed: song == null ? null : () => showSongOptions(context, song),
                      ),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onHorizontalDragEnd: (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v < -300) player.next();
                      if (v > 300) player.previous();
                    },
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Hero(
                        tag: 'now-playing-art',
                        child: AnimatedScale(
                          scale: state.isPlaying ? 1 : 0.9,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutBack,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: colors.first.withValues(alpha: 0.45),
                                  blurRadius: 48,
                                  offset: const Offset(0, 20),
                                ),
                              ],
                            ),
                            child: LayoutBuilder(
                              builder: (_, c) => CachedArtwork(
                                songId: song?.id,
                                width: c.maxWidth,
                                height: c.maxWidth,
                                borderRadius: 28,
                                iconSize: 96,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song?.title ?? 'Nenhuma música',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              song?.displayArtist ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        iconSize: 30,
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                          child: Icon(
                            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            key: ValueKey(isFavorite),
                            color: isFavorite ? AppColors.accent : Colors.white,
                          ),
                        ),
                        onPressed: song == null
                            ? null
                            : () => ref.read(favoritesProvider.notifier).toggle(song.id),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
                    ),
                    child: Slider(
                      min: 0,
                      max: maxMs > 0 ? maxMs : 1,
                      value: sliderValue.clamp(0, maxMs > 0 ? maxMs : 1).toDouble(),
                      onChanged: maxMs > 0 ? (v) => setState(() => _dragValue = v) : null,
                      onChangeEnd: (v) {
                        player.seek(Duration(milliseconds: v.round()));
                        setState(() => _dragValue = null);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formatDuration(Duration(milliseconds: sliderValue.round())),
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                        Text(
                          formatDuration(duration),
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: state.shuffle ? AppColors.primary : AppColors.textTertiary,
                        ),
                        onPressed: player.toggleShuffle,
                      ),
                      IconButton(
                        iconSize: 30,
                        icon: const Icon(Icons.replay_10_rounded),
                        onPressed: player.rewind10,
                      ),
                      IconButton(
                        iconSize: 42,
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: player.previous,
                      ),
                      GestureDetector(
                        onTap: player.togglePlayPause,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.25),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              key: ValueKey(state.isPlaying),
                              color: Colors.black,
                              size: 42,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        iconSize: 42,
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: player.next,
                      ),
                      IconButton(
                        iconSize: 30,
                        icon: const Icon(Icons.forward_10_rounded),
                        onPressed: player.forward10,
                      ),
                      IconButton(
                        icon: Icon(
                          state.loopMode == LoopMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          color: state.loopMode == LoopMode.off
                              ? AppColors.textTertiary
                              : AppColors.primary,
                        ),
                        onPressed: player.cycleRepeat,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: const Icon(Icons.queue_music_rounded, color: AppColors.textSecondary),
                    label: const Text('Fila de reprodução',
                        style: TextStyle(color: AppColors.textSecondary)),
                    onPressed: () => showQueueSheet(context),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
