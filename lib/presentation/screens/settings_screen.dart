import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../../domain/notifiers/update_notifier.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/update_dialog.dart';
import 'folders_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Mostra a versão instalada sem esperar o usuário tocar em "Verificar".
    Future.microtask(() {
      if (ref.read(updateProvider).currentVersion == null) {
        ref.read(updateProvider.notifier).check();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(libraryProvider).valueOrNull;
    final update = ref.watch(updateProvider);
    final folders = lib?.folders ?? const [];
    final minDuration = lib?.minDurationSeconds ?? 30;

    return GradientScaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const _Section('Biblioteca'),
          ListTile(
            leading: const Icon(Icons.radar_rounded, color: AppColors.primary),
            title: const Text('Escanear pastas agora'),
            subtitle: const Text('Procura músicas novas no armazenamento do aparelho',
                style: TextStyle(color: AppColors.textTertiary)),
            onTap: () => scanWithFeedback(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined, color: AppColors.primary),
            title: const Text('Ignorar áudios curtos'),
            subtitle: Text(
              minDuration == 0 ? 'Mostrar todos os áudios' : 'Menos de $minDuration segundos',
              style: const TextStyle(color: AppColors.textTertiary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Slider(
              min: 0,
              max: 120,
              divisions: 8,
              value: minDuration.toDouble().clamp(0, 120),
              label: '${minDuration}s',
              onChanged: (v) => ref.read(libraryProvider.notifier).setMinDuration(v.round()),
            ),
          ),
          const _Section('Pastas escaneadas'),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Desmarque pastas que não devem aparecer (ex.: áudios do WhatsApp, gravações).',
              style: TextStyle(color: AppColors.textTertiary, fontSize: 13),
            ),
          ),
          if (folders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Nenhuma pasta com áudio encontrada.',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          for (final f in folders)
            SwitchListTile(
              secondary: Icon(
                f.included ? Icons.folder_rounded : Icons.folder_off_outlined,
                color: f.included ? AppColors.primary : AppColors.textTertiary,
              ),
              title: Text(f.name),
              subtitle: Text('${f.songCount} • ${f.displayPath}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
              value: f.included,
              onChanged: (v) => ref.read(libraryProvider.notifier).setFolderIncluded(f.path, v),
            ),
          const _Section('Atualizações'),
          ListTile(
            leading: const Icon(Icons.system_update_rounded, color: AppColors.primary),
            title: const Text('Verificar atualizações'),
            subtitle: Text(
              _updateLabel(update),
              style: const TextStyle(color: AppColors.textTertiary),
            ),
            trailing: update.status == UpdateStatus.checking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  )
                : null,
            onTap: () async {
              final info = await ref.read(updateProvider.notifier).check();
              if (!context.mounted) return;
              if (info != null) {
                await showUpdateDialog(context);
              } else if (ref.read(updateProvider).status == UpdateStatus.upToDate) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Você já está na versão mais recente.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  String _updateLabel(UpdateState s) {
    final version = s.currentVersion == null ? '' : 'Versão instalada: ${s.currentVersion}. ';
    return switch (s.status) {
      UpdateStatus.checking => '${version}Verificando...',
      UpdateStatus.available => '${version}Nova versão ${s.info?.version} disponível!',
      UpdateStatus.upToDate => '${version}Você está na versão mais recente.',
      UpdateStatus.error => '${version}Não foi possível verificar agora.',
      _ => '${version}Compara com a última versão publicada no GitHub.',
    };
  }
}

class _Section extends StatelessWidget {
  final String title;

  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
