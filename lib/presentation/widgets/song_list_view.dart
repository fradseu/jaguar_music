import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/custom_order_notifier.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../../domain/notifiers/playlist_notifier.dart';
import 'song_actions.dart';
import 'song_tile.dart';

/// Lista de músicas com cabeçalho (contagem + Aleatório/Reproduzir).
/// Toque longo entra no modo de seleção múltipla (playlist, mover, excluir).
/// Com [orderKey], o botão "Organizar" permite arrastar as músicas e a ordem
/// fica salva para aquela lista.
class SongListView extends ConsumerStatefulWidget {
  final List<SongModel> songs;
  final Widget? headerTrailing;
  final Widget? empty;
  final String? orderKey;

  const SongListView({
    super.key,
    required this.songs,
    this.headerTrailing,
    this.empty,
    this.orderKey,
  });

  @override
  ConsumerState<SongListView> createState() => _SongListViewState();
}

class _SongListViewState extends ConsumerState<SongListView> {
  final Set<int> _selected = {};
  bool _organizing = false;

  bool get _selecting => _selected.isNotEmpty;

  List<SongModel> _ordered(Map<String, List<int>> orders) {
    final key = widget.orderKey;
    return key == null
        ? widget.songs
        : applyCustomOrder(widget.songs, orders[key]);
  }

  void _startOrganizing() => setState(() {
    _selected.clear();
    _organizing = true;
  });

  void _reorder(List<SongModel> songs, int oldIndex, int newIndex) {
    final ids = reorderList([for (final s in songs) s.id], oldIndex, newIndex);
    ref.read(customOrderProvider.notifier).setOrder(widget.orderKey!, ids);
  }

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

  List<SongModel> get _selectedSongs => _ordered(
    ref.read(customOrderProvider),
  ).where((s) => _selected.contains(s.id)).toList();

  Future<void> _act(
    Future<void> Function(BuildContext, ProviderContainer, List<SongModel>)
    action,
  ) async {
    final songs = _selectedSongs;
    final container = ProviderScope.containerOf(context, listen: false);
    _clear();
    await action(context, container, songs);
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(customOrderProvider);
    final songs = _ordered(orders);
    final hasCustomOrder =
        widget.orderKey != null && orders.containsKey(widget.orderKey);
    if (songs.isEmpty) {
      return widget.empty ??
          const Center(
            child: Text(
              'Nenhuma música aqui ainda',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          );
    }
    final player = ref.read(playerProvider.notifier);

    return PopScope(
      canPop: !_selecting && !_organizing,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _organizing ? setState(() => _organizing = false) : _clear();
      },
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _organizing
                ? _OrganizeBar(
                    key: const ValueKey('organize'),
                    canRestore: hasCustomOrder,
                    onRestore: () => ref
                        .read(customOrderProvider.notifier)
                        .clear(widget.orderKey!),
                    onDone: () => setState(() => _organizing = false),
                  )
                : _selecting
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
                    onOrganize: widget.orderKey == null
                        ? null
                        : _startOrganizing,
                    onPlaylist: () => _act(SongActions.addToPlaylist),
                    onMove: () => _act(SongActions.move),
                    onDelete: () => _act(SongActions.delete),
                  )
                : const SizedBox.shrink(key: ValueKey('none')),
          ),
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (!_selecting && !_organizing) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
                      child: Row(
                        children: [
                          Text(
                            '${songs.length} ${songs.length == 1 ? 'música' : 'músicas'}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 15,
                            ),
                          ),
                          const Spacer(),
                          if (widget.orderKey != null)
                            TextButton.icon(
                              onPressed: _startOrganizing,
                              icon: const Icon(
                                Icons.drag_handle_rounded,
                                size: 20,
                              ),
                              label: const Text('Organizar'),
                            ),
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
                if (_organizing)
                  SliverReorderableList(
                    itemCount: songs.length,
                    onReorderItem: (o, n) => _reorder(songs, o, n),
                    proxyDecorator: (child, _, _) => Material(
                      color: AppColors.surfaceLight,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(18),
                      child: child,
                    ),
                    itemBuilder: (_, i) {
                      final song = songs[i];
                      return ReorderableDelayedDragStartListener(
                        key: ValueKey(song.id),
                        index: i,
                        child: SongTile(
                          song: song,
                          onTap: () {},
                          onLongPress: () {},
                          trailing: ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Icon(
                                Icons.drag_handle_rounded,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  )
                else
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

class _OrganizeBar extends StatelessWidget {
  const _OrganizeBar({
    super.key,
    required this.canRestore,
    required this.onRestore,
    required this.onDone,
  });

  final bool canRestore;
  final VoidCallback onRestore;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Arraste pela alça ☰ para organizar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (canRestore)
            TextButton(onPressed: onRestore, child: const Text('Restaurar')),
          FilledButton(onPressed: onDone, child: const Text('Concluir')),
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
    this.onOrganize,
    required this.onPlaylist,
    required this.onMove,
    required this.onDelete,
  });

  final int count;
  final bool allSelected;
  final VoidCallback onClose;
  final VoidCallback onSelectAll;
  final VoidCallback? onOrganize;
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
            icon: Icon(
              allSelected ? Icons.deselect_rounded : Icons.select_all_rounded,
            ),
            onPressed: onSelectAll,
          ),
          if (onOrganize != null)
            IconButton(
              tooltip: 'Organizar (arrastar)',
              icon: const Icon(Icons.drag_handle_rounded),
              onPressed: onOrganize,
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
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.error,
            ),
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
