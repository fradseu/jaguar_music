import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/song_model.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_list_view.dart';

/// Tela genérica para uma pasta ou álbum. As músicas são lidas da biblioteca a
/// cada mudança, então renomear, mover ou excluir aparece na hora.
class SongCollectionScreen extends ConsumerWidget {
  final String title;
  final String? subtitle;
  final List<SongModel> Function(LibraryState library) select;

  /// Chave da ordem manual desta lista (ex.: `folder:<caminho>`).
  final String? orderKey;

  const SongCollectionScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.select,
    this.orderKey,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider).valueOrNull;
    final songs = library == null ? const <SongModel>[] : select(library);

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
          SongListView(songs: songs, orderKey: orderKey),
          const Align(alignment: Alignment.bottomCenter, child: SafeArea(child: MiniPlayer())),
        ],
      ),
    );
  }
}
