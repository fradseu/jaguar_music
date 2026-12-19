import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/album_model.dart';
import '../screens/song_collection_screen.dart';
import 'cached_artwork.dart';

class AlbumCard extends StatelessWidget {
  final AlbumModel album;

  const AlbumCard({super.key, required this.album});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SongCollectionScreen(
          title: album.title,
          subtitle: '${album.artist ?? 'Artista desconhecido'} • ${album.durationFormatted}',
          orderKey: 'album:${album.id}',
          select: (l) =>
              l.albums.where((a) => a.id == album.id).firstOrNull?.songs ?? const [],
        ),
      )),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (_, c) => CachedArtwork(
                songId: album.songs.isEmpty ? album.id : album.songs.first.id,
                width: c.maxWidth,
                height: c.maxHeight,
                borderRadius: 20,
                iconSize: 48,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            album.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            '${album.artist ?? 'Desconhecido'} • ${album.songCount}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textTertiary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
