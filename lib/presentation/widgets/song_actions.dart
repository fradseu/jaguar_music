import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/library_utils.dart';
import '../../data/models/song_model.dart';
import '../../domain/notifiers/library_notifier.dart';
import '../../domain/notifiers/playlist_notifier.dart';
import '../screens/create_playlist_dialog.dart';

/// Ações sobre músicas (uma ou várias): playlist, renomear, mover de pasta e excluir.
///
/// Recebem o [ProviderContainer] (ProviderScope.containerOf) em vez de um WidgetRef,
/// porque costumam ser chamadas depois que a folha de opções já foi fechada.
class SongActions {
  SongActions._();

  static void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  static String _count(int n) => n == 1 ? '1 música' : '$n músicas';

  static Future<void> _run(
    BuildContext context,
    Future<bool> Function() op, {
    required String success,
  }) async {
    // Guarda o messenger antes: a linha da música pode sumir depois da operação.
    final messenger = ScaffoldMessenger.of(context);
    void show(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    try {
      final done = await op();
      show(done ? success : 'Operação cancelada.');
    } on PlatformException catch (e) {
      show('Não foi possível concluir: ${e.message ?? e.code}');
    }
  }

  // ---------------------------------------------------------------- playlist

  static Future<void> addToPlaylist(
    BuildContext context,
    ProviderContainer ref,
    List<SongModel> songs,
  ) async {
    final playlists = ref.read(playlistProvider).valueOrNull ?? const [];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Adicionar ${_count(songs.length)} à playlist',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(Icons.add_rounded, color: AppColors.primary),
              title: const Text('Nova playlist'),
              onTap: () => Navigator.pop(ctx, '__new__'),
            ),
            for (final p in playlists)
              ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: Text(p.name),
                subtitle: Text('${p.songCount} músicas',
                    style: const TextStyle(color: AppColors.textTertiary)),
                onTap: () => Navigator.pop(ctx, p.id),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;

    var playlistId = chosen;
    if (chosen == '__new__') {
      final created = await showDialog<String>(
        context: context,
        builder: (_) => const CreatePlaylistDialog(),
      );
      if (created == null) return;
      playlistId = created;
    }
    await ref
        .read(playlistProvider.notifier)
        .addSongsToPlaylist(playlistId, songs.map((s) => s.id).toList());
    if (context.mounted) _snack(context, '${_count(songs.length)} adicionada(s) à playlist.');
  }

  // ---------------------------------------------------------------- renomear

  static Future<void> rename(BuildContext context, ProviderContainer ref, SongModel song) async {
    final fileName = song.data.split('/').last;
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;

    final newName = await promptText(
      context,
      title: 'Renomear arquivo',
      initial: base,
      hint: 'Nome do arquivo',
      confirm: 'Renomear',
    );
    if (newName == null || newName == base || !context.mounted) return;
    await _run(
      context,
      () => ref.read(libraryProvider.notifier).renameSong(song.id, newName),
      success: 'Arquivo renomeado.',
    );
  }

  // ---------------------------------------------------------------- mover

  static Future<void> move(BuildContext context, ProviderContainer ref, List<SongModel> songs) async {
    final folders = (ref.read(libraryProvider).valueOrNull?.folders ?? const [])
        .where((f) => FolderUtils.isValidDestination(f.path))
        .toList();
    final current = songs.map((s) => s.folder).toSet();

    final destination = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, controller) => ListView(
          controller: controller,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Mover ${_count(songs.length)} para...',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(Icons.create_new_folder_rounded, color: AppColors.primary),
              title: const Text('Criar nova pasta'),
              subtitle: const Text('Dentro de Música (Music)',
                  style: TextStyle(color: AppColors.textTertiary)),
              onTap: () async {
                final name = await promptText(
                  ctx,
                  title: 'Nova pasta',
                  hint: 'Nome da pasta',
                  confirm: 'Criar e mover',
                );
                if (name != null && name.isNotEmpty && ctx.mounted) {
                  Navigator.pop(ctx, FolderUtils.newFolderUnderMusic(name));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.library_music_rounded),
              title: const Text('Music'),
              subtitle: const Text('Pasta principal de músicas',
                  style: TextStyle(color: AppColors.textTertiary)),
              onTap: () => Navigator.pop(ctx, 'Music/'),
            ),
            for (final f in folders)
              if (!current.contains(f.path))
                ListTile(
                  leading: const Icon(Icons.folder_rounded, color: AppColors.primary),
                  title: Text(f.name),
                  subtitle: Text(f.displayPath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                  onTap: () => Navigator.pop(ctx, FolderUtils.toRelativePath(f.path)),
                ),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'O Android só permite mover músicas para pastas dentro de Music, Podcasts, '
                'Audiobooks, Ringtones, Notifications, Alarms e Recordings.',
                style: TextStyle(color: AppColors.textTertiary, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
    if (destination == null || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(libraryProvider.notifier)
          .moveSongs(songs.map((s) => s.id).toList(), destination),
      success: '${_count(songs.length)} movida(s) para ${destination.replaceAll(RegExp(r'/$'), '')}.',
    );
  }

  // ---------------------------------------------------------------- excluir

  static Future<void> delete(BuildContext context, ProviderContainer ref, List<SongModel> songs) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 36),
        title: Text('Excluir ${_count(songs.length)} do aparelho?'),
        content: Text(
          songs.length == 1
              ? '"${songs.first.title}" será apagada do armazenamento do celular.'
              : 'Os arquivos serão apagados do armazenamento do celular.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(
      context,
      () => ref.read(libraryProvider.notifier).deleteSongs(songs.map((s) => s.id).toList()),
      success: '${_count(songs.length)} excluída(s).',
    );
  }
}

/// Diálogo simples com um campo de texto.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  String confirm = 'OK',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(title: title, initial: initial, hint: hint, confirm: confirm),
  );
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.initial,
    required this.hint,
    required this.confirm,
  });

  final String title;
  final String initial;
  final String hint;
  final String confirm;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _submit, child: Text(widget.confirm)),
      ],
    );
  }
}
