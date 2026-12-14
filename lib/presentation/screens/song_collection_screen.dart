import 'package:flutter/material.dart';

import '../../data/models/song_model.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_list_view.dart';

/// Tela genérica para uma pasta, álbum ou playlist.
class SongCollectionScreen extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<SongModel> songs;

  const SongCollectionScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle != null)
              Text(subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400)),
          ],
        ),
      ),
      body: Stack(
        children: [
          SongListView(songs: songs),
          const Align(alignment: Alignment.bottomCenter, child: SafeArea(child: MiniPlayer())),
        ],
      ),
    );
  }
}
