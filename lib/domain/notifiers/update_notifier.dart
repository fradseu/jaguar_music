import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/update_service.dart';
import 'services_provider.dart';

enum UpdateStatus { idle, checking, upToDate, available, downloading, readyToInstall, error }

class UpdateState {
  final UpdateStatus status;
  final UpdateInfo? info;
  final double progress;
  final String? error;
  final String? currentVersion;

  const UpdateState({
    this.status = UpdateStatus.idle,
    this.info,
    this.progress = 0,
    this.error,
    this.currentVersion,
  });

  UpdateState copyWith({
    UpdateStatus? status,
    UpdateInfo? info,
    double? progress,
    String? error,
    String? currentVersion,
  }) =>
      UpdateState(
        status: status ?? this.status,
        info: info ?? this.info,
        progress: progress ?? this.progress,
        error: error,
        currentVersion: currentVersion ?? this.currentVersion,
      );
}

final updateProvider = StateNotifierProvider<UpdateNotifier, UpdateState>((ref) {
  return UpdateNotifier(ref.watch(updateServiceProvider));
});

class UpdateNotifier extends StateNotifier<UpdateState> {
  UpdateNotifier(this._service) : super(const UpdateState());

  final UpdateService _service;

  Future<UpdateInfo?> check() async {
    if (state.status == UpdateStatus.downloading) return state.info;
    state = state.copyWith(status: UpdateStatus.checking);
    try {
      final current = await _service.currentVersion();
      final info = await _service.checkForUpdate();
      state = UpdateState(
        status: info == null ? UpdateStatus.upToDate : UpdateStatus.available,
        info: info,
        currentVersion: current,
      );
      return info;
    } catch (e) {
      state = state.copyWith(status: UpdateStatus.error, error: e.toString());
      return null;
    }
  }

  /// Baixa e abre o instalador. Se o Android ainda não permitir instalar apps
  /// desta fonte, abre a tela de permissão e retorna false.
  Future<bool> downloadAndInstall() async {
    final info = state.info;
    if (info == null) return false;
    try {
      if (!await _service.canInstall()) {
        await _service.openInstallSettings();
        return false;
      }
      state = state.copyWith(status: UpdateStatus.downloading, progress: 0);
      final apk = await _service.downloadApk(
        info,
        onProgress: (p) => state = state.copyWith(progress: p),
      );
      state = state.copyWith(status: UpdateStatus.readyToInstall, progress: 1);
      await _service.install(apk);
      return true;
    } catch (e) {
      state = state.copyWith(status: UpdateStatus.error, error: e.toString());
      return false;
    }
  }
}
