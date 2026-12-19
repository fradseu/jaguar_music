import 'package:hive_flutter/hive_flutter.dart';

/// Ordem manual (arrastar e soltar) de cada lista, guardada por chave:
/// `all` (Faixas), `favorites`, `folder:<caminho>` e `album:<id>`.
class CustomOrderRepository {
  static const _boxName = 'custom_order';
  Box<String>? _box;

  Future<Box<String>> get _orderBox async =>
      _box ??= await Hive.openBox<String>(_boxName);

  Future<Map<String, List<int>>> loadAll() async {
    final box = await _orderBox;
    return {
      for (final key in box.keys.cast<String>())
        key: _decode(box.get(key) ?? ''),
    };
  }

  Future<void> save(String key, List<int> ids) async =>
      (await _orderBox).put(key, ids.join(','));

  Future<void> clear(String key) async => (await _orderBox).delete(key);

  static List<int> _decode(String raw) => raw.isEmpty
      ? const []
      : raw.split(',').map(int.tryParse).whereType<int>().toList();
}
