import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/repositories/artwork_repository.dart';

/// Capa da música (embutida no arquivo). Sem capa, mostra um gradiente colorido.
class CachedArtwork extends ConsumerWidget {
  final int? songId;
  final double width;
  final double height;
  final double borderRadius;
  final double iconSize;

  const CachedArtwork({
    super.key,
    this.songId,
    this.width = 48,
    this.height = 48,
    this.borderRadius = 12,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = songId == null ? null : ref.watch(songArtProvider(songId!)).valueOrNull;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: art != null
              ? Image.memory(
                  art,
                  key: ValueKey('art$songId'),
                  fit: BoxFit.cover,
                  width: width,
                  height: height,
                  gaplessPlayback: true,
                )
              : _fallback(),
        ),
      ),
    );
  }

  Widget _fallback() {
    final colors = AppColors.gradientFor(songId ?? 0);
    return DecoratedBox(
      key: const ValueKey('fallback'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(Icons.music_note_rounded, color: Colors.white70, size: iconSize),
      ),
    );
  }
}
