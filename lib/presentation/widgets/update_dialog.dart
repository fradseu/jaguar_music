import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/update_notifier.dart';

/// Diálogo de "Nova versão disponível" com barra de progresso do download.
Future<void> showUpdateDialog(BuildContext context) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _UpdateDialog(),
  );
}

class _UpdateDialog extends ConsumerWidget {
  const _UpdateDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateProvider);
    final info = state.info;
    final downloading = state.status == UpdateStatus.downloading;

    return AlertDialog(
      icon: const Icon(Icons.system_update_rounded, color: AppColors.primary, size: 40),
      title: Text('Nova versão ${info?.version ?? ''}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.currentVersion != null)
              Text('Você está na versão ${state.currentVersion}.',
                  style: const TextStyle(color: AppColors.textSecondary)),
            if (info != null && info.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Novidades', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(info.notes, style: const TextStyle(color: AppColors.textSecondary)),
            ],
            if (downloading || state.status == UpdateStatus.readyToInstall) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: state.progress > 0 ? state.progress : null,
                color: AppColors.primary,
                backgroundColor: AppColors.glass,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text('${(state.progress * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
            ],
            if (state.status == UpdateStatus.error) ...[
              const SizedBox(height: 12),
              Text('Erro: ${state.error}', style: const TextStyle(color: AppColors.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: downloading ? null : () => Navigator.pop(context),
          child: const Text('Depois'),
        ),
        FilledButton(
          onPressed: downloading
              ? null
              : () async {
                  final started = await ref.read(updateProvider.notifier).downloadAndInstall();
                  if (!started && context.mounted &&
                      ref.read(updateProvider).status != UpdateStatus.error) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                        'Permita "instalar apps desconhecidos" para o Jaguar Music e toque em Atualizar de novo.',
                      ),
                    ));
                  }
                },
          child: Text(downloading ? 'Baixando...' : 'Atualizar'),
        ),
      ],
    );
  }
}
