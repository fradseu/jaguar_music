import 'package:hive_flutter/hive_flutter.dart';

/// Favoritos persistidos localmente (ids das músicas no MediaStore).
class FavoritesRepository {
  static const _boxName = 'favorites';
  Box<int>? _box;

  Future<Box<int>> get _favBox async => _box ??= await Hive.openBox<int>(_boxName);

  Future<Set<int>> load() async => (await _favBox).values.toSet();

  Future<void> add(int songId) async => (await _favBox).put(songId.toString(), songId);

  Future<void> remove(int songId) async => (await _favBox).delete(songId.toString());
}
