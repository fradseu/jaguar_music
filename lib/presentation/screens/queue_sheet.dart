import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/player_notifier.dart';
import '../widgets/cached_artwork.dart';

Future<void> showQueueSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _QueueSheet(),
  );
}

class _QueueSheet extends ConsumerWidget {
  const _QueueSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final queue = state.queue;
    final currentIndex = state.currentSong == null ? -1 : queue.indexOf(state.currentSong!);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (_, controller) => Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Fila de reprodução',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              itemCount: queue.length,
              itemBuilder: (_, i) {
                final s = queue[i];
                final isCurrent = i == currentIndex;
                return ListTile(
                  leading: CachedArtwork(songId: s.id, width: 44, height: 44),
                  title: Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: isCurrent ? AppColors.primary : null),
                  ),
                  subtitle: Text(s.displayArtist,
                      maxLines: 1, style: const TextStyle(color: AppColors.textTertiary)),
                  trailing: isCurrent
                      ? const Icon(Icons.graphic_eq_rounded, color: AppColors.primary)
                      : null,
                  onTap: () => ref.read(playerProvider.notifier).playAt(i),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
