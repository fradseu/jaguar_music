import 'package:flutter/services.dart';

/// Ponte com FileOpsHandler.kt (renomear, mover e excluir arquivos de música).
/// Retorna true se concluiu e false se o usuário cancelou a confirmação do Android.
class FileOpsSource {
  static const _channel = MethodChannel('jaguar_music/files');

  Future<bool> delete(List<int> songIds) async =>
      await _channel.invokeMethod<bool>('delete', {'ids': songIds}) ?? false;

  Future<bool> rename(int songId, String newName) async =>
      await _channel.invokeMethod<bool>('rename', {'id': songId, 'name': newName}) ?? false;

  /// [relativePath] relativo ao armazenamento interno, ex.: "Music/Forró/".
  Future<bool> move(List<int> songIds, String relativePath) async =>
      await _channel.invokeMethod<bool>(
        'move',
        {'ids': songIds, 'relativePath': relativePath},
      ) ??
      false;
}
