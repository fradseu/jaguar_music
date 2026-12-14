import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/version_utils.dart';

class UpdateInfo {
  final String version;
  final String tagName;
  final String notes;
  final String apkUrl;
  final int apkSize;
  final String htmlUrl;

  const UpdateInfo({
    required this.version,
    required this.tagName,
    required this.notes,
    required this.apkUrl,
    required this.apkSize,
    required this.htmlUrl,
  });
}

/// Auto update via GitHub Releases:
/// 1. lê a última release pública do repositório;
/// 2. compara a tag (ex.: v1.2.0) com a versão instalada;
/// 3. baixa o APK anexado à release e abre o instalador do Android.
/// O Android só aceita instalar por cima se o APK tiver a mesma assinatura.
class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _channel = MethodChannel('jaguar_music/updater');

  Future<String> currentVersion() async => (await PackageInfo.fromPlatform()).version;

  /// Retorna a atualização disponível, ou null se já estiver na última versão.
  Future<UpdateInfo?> checkForUpdate() async {
    final response = await _client.get(
      Uri.parse(
        'https://api.github.com/repos/${AppConstants.githubRepo}/releases/latest',
      ),
      headers: {'Accept': 'application/vnd.github+json'},
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 404) return null; // nenhuma release publicada ainda
    if (response.statusCode != 200) {
      throw HttpException('GitHub respondeu ${response.statusCode}');
    }

    final info = parseRelease(jsonDecode(response.body) as Map<String, dynamic>);
    if (info == null) return null;

    final current = await currentVersion();
    return VersionUtils.isNewer(info.version, current) ? info : null;
  }

  /// Extrai a versão e o APK de uma resposta de /releases/latest.
  static UpdateInfo? parseRelease(Map<String, dynamic> json) {
    if (json['draft'] == true || json['prerelease'] == true) return null;
    final tag = (json['tag_name'] as String?) ?? '';
    final assets = (json['assets'] as List?) ?? const [];
    final apk = assets.cast<Map<String, dynamic>>().where(
          (a) => (a['name'] as String? ?? '').toLowerCase().endsWith('.apk'),
        );
    if (tag.isEmpty || apk.isEmpty) return null;
    final asset = apk.first;
    return UpdateInfo(
      version: tag.replaceFirst(RegExp('^[vV]'), ''),
      tagName: tag,
      notes: (json['body'] as String?)?.trim() ?? '',
      apkUrl: asset['browser_download_url'] as String,
      apkSize: (asset['size'] as num?)?.toInt() ?? 0,
      htmlUrl: (json['html_url'] as String?) ?? '',
    );
  }

  /// Baixa o APK para o cache, informando o progresso (0..1).
  Future<File> downloadApk(UpdateInfo info, {void Function(double)? onProgress}) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File('${dir.path}/jaguar_music-${info.version}.apk');

    final request = http.Request('GET', Uri.parse(info.apkUrl));
    final response = await _client.send(request);
    if (response.statusCode != 200) {
      throw HttpException('Falha no download (${response.statusCode})');
    }

    final total = response.contentLength ?? info.apkSize;
    var received = 0;
    final sink = file.openWrite();
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call(received / total);
      }
    } finally {
      await sink.close();
    }
    return file;
  }

  Future<bool> canInstall() async =>
      await _channel.invokeMethod<bool>('canInstall') ?? false;

  Future<void> openInstallSettings() => _channel.invokeMethod('openInstallSettings');

  Future<void> install(File apk) =>
      _channel.invokeMethod('installApk', {'path': apk.path});
}
