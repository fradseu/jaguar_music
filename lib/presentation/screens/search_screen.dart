import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/library_utils.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_tile.dart';

/// Busca instantânea por título, artista, álbum ou nome do arquivo (ignora acentos).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(libraryProvider).valueOrNull?.songs ?? const [];
    final results = _query.isEmpty ? const <SongModel>[] : LibraryUtils.search(all, _query);

    return GradientScaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Músicas, artistas, álbuns...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textTertiary),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          if (_query.isEmpty)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.manage_search_rounded, size: 72, color: AppColors.textTertiary),
                  SizedBox(height: 12),
                  Text('O que vamos ouvir hoje?',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                ],
              ),
            )
          else if (results.isEmpty)
            Center(
              child: Text('Nada encontrado para "$_query"',
                  style: const TextStyle(color: AppColors.textSecondary)),
            )
          else
            ListView.builder(
              padding: const EdgeInsets.only(bottom: 120),
              itemCount: results.length,
              itemBuilder: (_, i) => SongTile(
                song: results[i],
                onTap: () {
                  FocusScope.of(context).unfocus();
                  ref.read(playerProvider.notifier).playSong(results[i], List.of(results));
                },
              ),
            ),
          const Align(alignment: Alignment.bottomCenter, child: SafeArea(child: MiniPlayer())),
        ],
      ),
    );
  }
}
