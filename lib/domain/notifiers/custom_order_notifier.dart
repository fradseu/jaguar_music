import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/song_model.dart';
import '../../data/repositories/custom_order_repository.dart';

final customOrderRepositoryProvider = Provider<CustomOrderRepository>(
  (_) => CustomOrderRepository(),
);

/// Ordens manuais de todas as listas, carregadas uma vez e salvas a cada arraste.
final customOrderProvider =
    StateNotifierProvider<CustomOrderNotifier, Map<String, List<int>>>(
      (ref) => CustomOrderNotifier(ref.read(customOrderRepositoryProvider)),
    );

class CustomOrderNotifier extends StateNotifier<Map<String, List<int>>> {
  CustomOrderNotifier(this._repository) : super(const {}) {
    _load();
  }

  final CustomOrderRepository _repository;

  Future<void> _load() async {
    final saved = await _repository.loadAll();
    if (mounted) state = {...saved, ...state};
  }

  Future<void> setOrder(String key, List<int> ids) async {
    state = {...state, key: ids};
    await _repository.save(key, ids);
  }

  Future<void> clear(String key) async {
    if (!state.containsKey(key)) return;
    state = {...state}..remove(key);
    await _repository.clear(key);
  }
}

/// Aplica a ordem salva: as músicas que estão em [savedIds] vêm primeiro, na
/// ordem salva; as que não estão (novas) vêm depois, na ordem original.
List<SongModel> applyCustomOrder(List<SongModel> songs, List<int>? savedIds) {
  if (savedIds == null || savedIds.isEmpty) return songs;
  final position = {for (var i = 0; i < savedIds.length; i++) savedIds[i]: i};
  final ordered = songs.where((s) => position.containsKey(s.id)).toList()
    ..sort((a, b) => position[a.id]!.compareTo(position[b.id]!));
  return [...ordered, ...songs.where((s) => !position.containsKey(s.id))];
}
