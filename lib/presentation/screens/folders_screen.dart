import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/library_notifier.dart';
import 'song_collection_screen.dart';

/// Aba "Pastas": pastas do aparelho que têm músicas.
class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider).valueOrNull;
    final folders = lib?.folders.where((f) => f.included).toList() ?? const [];

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.read(libraryProvider.notifier).scan(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
            child: Row(
              children: [
                Text('${folders.length} pastas',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.radar_rounded, color: AppColors.primary),
                  label: const Text('Escanear'),
                  onPressed: () => scanWithFeedback(context, ref),
                ),
              ],
            ),
          ),
          for (final f in folders)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.glass,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.folder_rounded, color: AppColors.primary),
              ),
              title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${f.songCount} músicas • ${f.displayPath}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textTertiary, fontSize: 12.5),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SongCollectionScreen(
                  title: f.name,
                  subtitle: f.displayPath,
                  select: (l) => l.songsInFolder(f.path),
                  orderKey: 'folder:${f.path}',
                ),
              )),
            ),
        ],
      ),
    );
  }
}

Future<void> scanWithFeedback(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Escaneando pastas...')));
  try {
    final count = await ref.read(libraryProvider.notifier).scan();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Escaneamento concluído: $count arquivos verificados.')));
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Falha ao escanear: $e')));
  }
}
