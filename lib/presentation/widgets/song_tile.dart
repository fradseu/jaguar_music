import 'package:flutter/material.dart';
import '../../data/models/song_model.dart';
import '../../core/utils/format_duration.dart';
import 'cached_artwork.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final VoidCallback? onTap;

  const SongTile({
    super.key,
    required this.song,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A3C), // Dark purple background for tiles
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CachedArtwork(
          albumId: song.albumId,
          width: 48,
          height: 48,
          borderRadius: 8,
        ),
        title: Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '<${song.artist ?? 'unknown'}> - ${song.album ?? 'Download'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              formatDuration(song.durationDuration),
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.more_vert, color: Colors.white54, size: 20),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
