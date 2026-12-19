import 'package:flutter_test/flutter_test.dart';
import 'package:jaguar_music/core/utils/library_utils.dart';
import 'package:jaguar_music/core/utils/version_utils.dart';
import 'package:jaguar_music/data/models/song_model.dart';
import 'package:jaguar_music/domain/notifiers/custom_order_notifier.dart';
import 'package:jaguar_music/domain/notifiers/playlist_notifier.dart';
import 'package:jaguar_music/domain/services/update_service.dart';

SongModel song(int id, String title, String path, {int seconds = 180, String? artist}) => SongModel(
      id: id,
      title: title,
      artist: artist,
      albumId: id % 2,
      album: 'Álbum ${id % 2}',
      duration: seconds * 1000,
      uri: 'content://media/external/audio/media/$id',
      data: path,
    );

void main() {
  group('VersionUtils', () {
    test('compara versões semânticas', () {
      expect(VersionUtils.isNewer('v1.2.0', '1.1.9'), isTrue);
      expect(VersionUtils.isNewer('1.10.0', '1.9.0'), isTrue);
      expect(VersionUtils.isNewer('v1.0.0', '1.0.0'), isFalse);
      expect(VersionUtils.isNewer('1.0.0', '1.0.1'), isFalse);
      expect(VersionUtils.compare('2.0', '2.0.0'), 0);
      expect(VersionUtils.compare('1.0.0+7', '1.0.0+3'), 0);
    });
  });

  group('UpdateService.parseRelease', () {
    test('lê tag e APK da release', () {
      final info = UpdateService.parseRelease({
        'tag_name': 'v1.3.0',
        'body': 'Novidades',
        'html_url': 'https://github.com/fradseu/jaguar_music/releases/tag/v1.3.0',
        'assets': [
          {'name': 'notas.txt', 'browser_download_url': 'x', 'size': 1},
          {'name': 'jaguar_music-v1.3.0.apk', 'browser_download_url': 'https://a/b.apk', 'size': 42},
        ],
      });
      expect(info, isNotNull);
      expect(info!.version, '1.3.0');
      expect(info.apkUrl, 'https://a/b.apk');
      expect(info.apkSize, 42);
    });

    test('ignora release sem APK ou pré-release', () {
      expect(UpdateService.parseRelease({'tag_name': 'v1.0.0', 'assets': []}), isNull);
      expect(
        UpdateService.parseRelease({
          'tag_name': 'v2.0.0',
          'prerelease': true,
          'assets': [
            {'name': 'a.apk', 'browser_download_url': 'u'},
          ],
        }),
        isNull,
      );
    });
  });

  group('LibraryUtils', () {
    final songs = [
      song(1, 'Coração Selvagem', '/storage/emulated/0/Music/Rock/a.mp3', artist: 'Belchior'),
      song(2, 'Hold On', '/storage/emulated/0/Download/b.mp3', artist: 'Sam & Dave'),
      song(3, 'Áudio 001', '/storage/emulated/0/WhatsApp/Media/c.opus', seconds: 8),
      song(4, 'Gravação', '/storage/emulated/0/Recordings/d.m4a'),
    ];

    test('filtra pastas excluídas (e subpastas) e áudios curtos', () {
      final result = LibraryUtils.filterSongs(
        songs,
        excludedFolders: {'/storage/emulated/0/Recordings'},
        minDurationSeconds: 30,
      );
      expect(result.map((s) => s.id), [1, 2]);
    });

    test('exclusão vale para subpastas', () {
      expect(LibraryUtils.isExcluded('/a/b/c', {'/a/b'}), isTrue);
      expect(LibraryUtils.isExcluded('/a/bc', {'/a/b'}), isFalse);
    });

    test('agrupa pastas com contagem e marca exclusões', () {
      final folders = LibraryUtils.groupFolders(
        songs,
        excludedFolders: {'/storage/emulated/0/Recordings'},
        minDurationSeconds: 30,
      );
      expect(folders.map((f) => f.name), ['Download', 'Recordings', 'Rock']);
      expect(folders.firstWhere((f) => f.name == 'Recordings').included, isFalse);
    });

    test('busca ignora acentos, caixa e aceita vários termos', () {
      expect(LibraryUtils.search(songs, 'coracao').single.id, 1);
      expect(LibraryUtils.search(songs, 'BELCHIOR selvagem').single.id, 1);
      expect(LibraryUtils.search(songs, 'b.mp3').single.id, 2);
      expect(LibraryUtils.search(songs, 'inexistente'), isEmpty);
    });

    test('agrupa álbuns', () {
      final albums = LibraryUtils.groupAlbums(songs);
      expect(albums.length, 2);
      expect(albums.fold<int>(0, (n, a) => n + a.songCount), 4);
    });
  });

  group('reorderList (arrastar e soltar)', () {
    test('move para baixo e para cima', () {
      expect(reorderList([1, 2, 3, 4], 0, 2), [2, 3, 1, 4]);
      expect(reorderList([1, 2, 3, 4], 3, 0), [4, 1, 2, 3]);
      expect(reorderList([1, 2, 3], 1, 1), [1, 2, 3]);
    });
  });

  group('FolderUtils', () {
    test('converte caminho absoluto em relativo', () {
      expect(FolderUtils.toRelativePath('/storage/emulated/0/Music/Rock'), 'Music/Rock/');
      expect(FolderUtils.toRelativePath('/storage/1234-ABCD/Music'), isNull);
    });

    test('só aceita destinos dentro das pastas de áudio do Android', () {
      expect(FolderUtils.isValidDestination('/storage/emulated/0/Music/Rock'), isTrue);
      expect(FolderUtils.isValidDestination('/storage/emulated/0/Download'), isFalse);
      expect(FolderUtils.isValidDestination('/storage/emulated/0/WhatsApp/Media'), isFalse);
    });

    test('nova pasta fica dentro de Music e sem caracteres inválidos', () {
      expect(FolderUtils.newFolderUnderMusic(' Forró/Antigo '), 'Music/Forró_Antigo/');
    });
  });

  group('applyCustomOrder', () {
    final songs = [song(1, 'A', '/m/a.mp3'), song(2, 'B', '/m/b.mp3'), song(3, 'C', '/m/c.mp3')];
    List<int> ids(List<SongModel> l) => [for (final s in l) s.id];

    test('sem ordem salva mantém a original', () {
      expect(ids(applyCustomOrder(songs, null)), [1, 2, 3]);
    });

    test('segue a ordem salva, ignora excluídas e põe novas no fim', () {
      expect(ids(applyCustomOrder(songs, [3, 99, 1])), [3, 1, 2]);
    });
  });
}
