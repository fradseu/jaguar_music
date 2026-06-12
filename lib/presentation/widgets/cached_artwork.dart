import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/artwork_repository.dart';

class CachedArtwork extends ConsumerWidget {
  final int? albumId;
  final double width;
  final double height;
  final double borderRadius;

  const CachedArtwork({
    super.key,
    this.albumId,
    this.width = 48,
    this.height = 48,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (albumId == null) return _fallback;

    final artAsync = ref.watch(albumArtProvider(albumId!));

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: artAsync.when(
          data: (bytes) =>
              bytes != null ? Image.memory(bytes, fit: BoxFit.cover) : _fallback,
          loading: () => _fallback,
          error: (_, _) => _fallback,
        ),
      ),
    );
  }

  Widget get _fallback => Container(
        width: width,
        height: height,
        color: Colors.grey[800],
        child: const Center(
          child: Icon(Icons.music_note, color: Colors.white38),
        ),
      );
}
