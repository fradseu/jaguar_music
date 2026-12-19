import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format_duration.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/favorites_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import 'cached_artwork.dart';
import 'equalizer_bars.dart';
import 'song_options_sheet.dart';

class SongTile extends ConsumerWidget {
  final SongModel song;
  final VoidCallback? onTap;

  /// Se informado, substitui o padrão (abrir o menu de opções).
  final VoidCallback? onLongPress;

  /// Modo de seleção múltipla: mostra a marcação e esconde o menu.
  final bool selectionMode;
  final bool selected;

  /// Widget no fim da linha no lugar do menu (ex.: alça de arrastar).
  final Widget? trailing;

  const SongTile({
    super.key,
    required this.song,
    this.onTap,
    this.onLongPress,
    this.selectionMode = false,
    this.selected = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerProvider.select((s) => s.currentSong?.id));
    final playing = ref.watch(playerProvider.select((s) => s.isPlaying));
    final isFavorite = ref.watch(favoritesProvider.select((f) => f.contains(song.id)));
    final isCurrent = current == song.id;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.16)
            : isCurrent
                ? AppColors.glass
                : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          onLongPress: onLongPress ?? () => showSongOptions(context, song),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    CachedArtwork(songId: song.id, width: 52, height: 52, borderRadius: 14),
                    if (selectionMode)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primary.withValues(alpha: 0.85) : Colors.black45,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          selected ? Icons.check_rounded : Icons.circle_outlined,
                          color: selected ? Colors.black : Colors.white70,
                        ),
                      )
                    else if (isCurrent)
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(child: EqualizerBars(animate: playing)),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent ? AppColors.primary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (isFavorite) ...[
                            const Icon(Icons.favorite_rounded, size: 13, color: AppColors.accent),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              '${song.displayArtist} • ${formatDuration(song.durationDuration)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.textTertiary, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing!
                else if (selectionMode)
                  const SizedBox(width: 12)
                else
                  IconButton(
                    icon: const Icon(Icons.more_vert_rounded, color: AppColors.textTertiary),
                    onPressed: () => showSongOptions(context, song),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
