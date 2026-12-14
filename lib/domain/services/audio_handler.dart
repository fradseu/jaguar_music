import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:home_widget/home_widget.dart';
import 'package:just_audio/just_audio.dart';

import '../../data/models/song_model.dart';

/// Handler único de áudio (criado uma única vez em AudioService.init no main).
/// Publica o estado para a notificação de mídia, tela de bloqueio e widget.
class JaguarAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  List<SongModel> _songs = [];

  JaguarAudioHandler() {
    _player.playbackEventStream.listen((_) => _broadcastState());
    _player.playingStream.listen((_) => _updateHomeWidget());
    _player.currentIndexStream.listen((index) {
      _publishMediaItem(index);
      _updateHomeWidget();
    });
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        _player.pause();
        _player.seek(Duration.zero, index: 0);
      }
    });
  }

  // ---------------------------------------------------------------- estado

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get playingStream => _player.playingStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;
  Stream<bool> get shuffleStream => _player.shuffleModeEnabledStream;
  Stream<LoopMode> get loopModeStream => _player.loopModeStream;

  bool get isPlaying => _player.playing;
  List<SongModel> get songQueue => List.unmodifiable(_songs);

  SongModel? get currentSong {
    final i = _player.currentIndex;
    return i != null && i < _songs.length ? _songs[i] : null;
  }

  // ---------------------------------------------------------------- fila

  /// Substitui a fila e começa a tocar a partir de [initialIndex].
  Future<void> playQueue(List<SongModel> songs, {int initialIndex = 0, bool shuffle = false}) async {
    if (songs.isEmpty) return;
    _songs = List.of(songs);
    queue.add(_songs.map(_toMediaItem).toList());

    await _player.setShuffleModeEnabled(shuffle);
    await _player.setAudioSources(
      _songs.map((s) => AudioSource.uri(Uri.parse(s.uri), tag: s)).toList(),
      initialIndex: initialIndex.clamp(0, _songs.length - 1),
      initialPosition: Duration.zero,
    );
    if (shuffle) await _player.shuffle();
    _publishMediaItem(_player.currentIndex);
    unawaited(_player.play());
  }

  MediaItem _toMediaItem(SongModel s) => MediaItem(
        id: s.uri,
        title: s.title,
        artist: s.displayArtist,
        album: s.album,
        duration: s.durationDuration,
        extras: {'songId': s.id},
      );

  void _publishMediaItem(int? index) {
    if (index == null || index >= _songs.length) return;
    mediaItem.add(_toMediaItem(_songs[index]));
  }

  // ---------------------------------------------------------------- comandos

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() async {
    // Comportamento comum de players: volta ao início se já passou de 3s.
    if (_player.position > const Duration(seconds: 3) || !_player.hasPrevious) {
      await _player.seek(Duration.zero);
    } else {
      await _player.seekToPrevious();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _songs.length) return;
    await _player.seek(Duration.zero, index: index);
    await _player.play();
  }

  Future<void> seekRelative(Duration offset) async {
    final duration = _player.duration ?? Duration.zero;
    var target = _player.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    await _player.seek(target);
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.none:
        await _player.setLoopMode(LoopMode.off);
      case AudioServiceRepeatMode.one:
        await _player.setLoopMode(LoopMode.one);
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        await _player.setLoopMode(LoopMode.all);
    }
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (enabled) await _player.shuffle();
    await _player.setShuffleModeEnabled(enabled);
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
  }

  // ---------------------------------------------------------------- notificação

  void _broadcastState() {
    final playing = _player.playing;
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _player.currentIndex,
    ));
  }

  // ---------------------------------------------------------------- widget

  void _updateHomeWidget() {
    final song = currentSong;
    HomeWidget.saveWidgetData('widget_song_title', song?.title ?? 'Nenhuma música');
    HomeWidget.saveWidgetData('widget_artist', song?.displayArtist ?? '');
    HomeWidget.saveWidgetData('widget_is_playing', _player.playing);
    HomeWidget.updateWidget(androidName: 'JaguarWidgetProvider');
  }

  Future<void> dispose() => _player.dispose();
}
