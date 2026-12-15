import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/player_notifier.dart';
import 'song_tile.dart';

/// Lista de músicas com cabeçalho (contagem + Aleatório/Reproduzir).
class SongListView extends ConsumerWidget {
  final List<SongModel> songs;
  final Widget? headerTrailing;
  final Widget? empty;

  const SongListView({super.key, required this.songs, this.headerTrailing, this.empty});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) {
      return empty ??
          const Center(
            child: Text('Nenhuma música aqui ainda',
                style: TextStyle(color: AppColors.textSecondary)),
          );
    }
    final player = ref.read(playerProvider.notifier);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
            child: Row(
              children: [
                Text(
                  '${songs.length} ${songs.length == 1 ? 'música' : 'músicas'}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
                const Spacer(),
                ?headerTrailing,
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: _PillButton(
                    icon: Icons.shuffle_rounded,
                    label: 'Aleatório',
                    onTap: () => player.playAll(songs, shuffle: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PillButton(
                    icon: Icons.play_arrow_rounded,
                    label: 'Reproduzir',
                    filled: true,
                    onTap: () => player.playAll(songs),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: songs.length,
          itemBuilder: (_, i) => SongTile(
            song: songs[i],
            onTap: () => player.playSong(songs[i], songs),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 110)),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: filled ? AppColors.accentGradient : null,
          color: filled ? null : AppColors.glass,
          borderRadius: BorderRadius.circular(28),
          border: filled ? null : Border.all(color: AppColors.glassBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: filled ? Colors.black : AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: filled ? Colors.black : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
