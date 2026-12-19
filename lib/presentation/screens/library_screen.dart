import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/custom_order_notifier.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../widgets/song_list_view.dart';

/// Aba "Faixas": todas as músicas das pastas incluídas.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);

    return library.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => _Message(
        icon: Icons.error_outline_rounded,
        text: 'Não foi possível ler suas músicas.\n$e',
        action: 'Tentar novamente',
        onAction: () => ref.read(libraryProvider.notifier).loadLibrary(),
      ),
      data: (lib) {
        if (!lib.hasPermission) {
          return _Message(
            icon: Icons.lock_open_rounded,
            text: 'Para encontrar suas músicas, o Jaguar precisa de acesso aos arquivos de áudio.',
            action: 'Permitir acesso',
            onAction: () => ref.read(libraryProvider.notifier).loadLibrary(),
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.read(libraryProvider.notifier).scan(),
          child: SongListView(
            songs: lib.songs,
            orderKey: 'all',
            headerTrailing: _SortButton(current: lib.sort),
            empty: _Message(
              icon: Icons.library_music_outlined,
              text: 'Nenhuma música encontrada.\nToque em escanear para procurar nas pastas do aparelho.',
              action: 'Escanear agora',
              onAction: () => ref.read(libraryProvider.notifier).scan(),
            ),
          ),
        );
      },
    );
  }
}

class _SortButton extends ConsumerWidget {
  final SongSort current;

  const _SortButton({required this.current});

  static const _labels = {
    SongSort.title: 'Título',
    SongSort.artist: 'Artista',
    SongSort.recent: 'Adicionadas recentemente',
    SongSort.duration: 'Duração',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<SongSort>(
      tooltip: 'Ordenar',
      icon: const Icon(Icons.swap_vert_rounded, color: AppColors.textSecondary),
      initialValue: current,
      color: AppColors.surfaceLight,
      onSelected: (sort) {
        // Escolher uma ordenação desfaz a ordem arrastada à mão.
        ref.read(customOrderProvider.notifier).clear('all');
        ref.read(libraryProvider.notifier).setSort(sort);
      },
      itemBuilder: (_) => [
        for (final e in _labels.entries)
          PopupMenuItem(value: e.key, child: Text(e.value)),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onAction;

  const _Message({
    required this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
