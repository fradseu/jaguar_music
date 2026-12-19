import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/player_notifier.dart';
import 'song_actions.dart';
import 'song_tile.dart';

/// Lista de músicas com cabeçalho (contagem + Aleatório/Reproduzir).
/// Toque longo entra no modo de seleção múltipla (playlist, mover, excluir).
class SongListView extends ConsumerStatefulWidget {
  final List<SongModel> songs;
  final Widget? headerTrailing;
  final Widget? empty;

  const SongListView({super.key, required this.songs, this.headerTrailing, this.empty});

  @override
  ConsumerState<SongListView> createState() => _SongListViewState();
}

class _SongListViewState extends ConsumerState<SongListView> {
  final Set<int> _selected = {};

  bool get _selecting => _selected.isNotEmpty;

  @override
  void didUpdateWidget(SongListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Remove da seleção músicas que sumiram (excluídas ou movidas para pasta oculta).
    final ids = widget.songs.map((s) => s.id).toSet();
    _selected.removeWhere((id) => !ids.contains(id));
  }

  void _toggle(int id) => setState(() {
        if (!_selected.remove(id)) _selected.add(id);
      });

  void _clear() => setState(_selected.clear);

  List<SongModel> get _selectedSongs =>
      widget.songs.where((s) => _selected.contains(s.id)).toList();

  Future<void> _act(
    Future<void> Function(BuildContext, ProviderContainer, List<SongModel>) action,
  ) async {
    final songs = _selectedSongs;
    final container = ProviderScope.containerOf(context, listen: false);
    _clear();
    await action(context, container, songs);
  }

  @override
  Widget build(BuildContext context) {
    final songs = widget.songs;
    if (songs.isEmpty) {
      return widget.empty ??
          const Center(
            child: Text('Nenhuma música aqui ainda',
                style: TextStyle(color: AppColors.textSecondary)),
          );
    }
    final player = ref.read(playerProvider.notifier);

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clear();
      },
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _selecting
                ? _SelectionBar(
                    key: const ValueKey('selection'),
                    count: _selected.length,
                    allSelected: _selected.length == songs.length,
                    onClose: _clear,
                    onSelectAll: () => setState(() {
                      _selected.length == songs.length
                          ? _selected.clear()
                          : _selected.addAll(songs.map((s) => s.id));
                    }),
                    onPlaylist: () => _act(SongActions.addToPlaylist),
                    onMove: () => _act(SongActions.move),
                    onDelete: () => _act(SongActions.delete),
                  )
                : const SizedBox.shrink(key: ValueKey('none')),
          ),
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (!_selecting) ...[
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
                          ?widget.headerTrailing,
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
                ],
                SliverList.builder(
                  itemCount: songs.length,
                  itemBuilder: (_, i) {
                    final song = songs[i];
                    return SongTile(
                      song: song,
                      selectionMode: _selecting,
                      selected: _selected.contains(song.id),
                      onTap: _selecting
                          ? () => _toggle(song.id)
                          : () => player.playSong(song, songs),
                      onLongPress: () => _toggle(song.id),
                    );
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    super.key,
    required this.count,
    required this.allSelected,
    required this.onClose,
    required this.onSelectAll,
    required this.onPlaylist,
    required this.onMove,
    required this.onDelete,
  });

  final int count;
  final bool allSelected;
  final VoidCallback onClose;
  final VoidCallback onSelectAll;
  final VoidCallback onPlaylist;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Cancelar seleção',
            icon: const Icon(Icons.close_rounded),
            onPressed: onClose,
          ),
          Expanded(
            child: Text(
              '$count selecionada${count == 1 ? '' : 's'}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: allSelected ? 'Limpar seleção' : 'Selecionar todas',
            icon: Icon(allSelected ? Icons.deselect_rounded : Icons.select_all_rounded),
            onPressed: onSelectAll,
          ),
          IconButton(
            tooltip: 'Adicionar à playlist',
            icon: const Icon(Icons.playlist_add_rounded),
            onPressed: onPlaylist,
          ),
          IconButton(
            tooltip: 'Mover para pasta',
            icon: const Icon(Icons.drive_file_move_rounded),
            onPressed: onMove,
          ),
          IconButton(
            tooltip: 'Excluir do aparelho',
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            onPressed: onDelete,
          ),
        ],
      ),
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
