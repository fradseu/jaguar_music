import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:just_audio/just_audio.dart';

import '../../data/models/song_model.dart';
import '../services/audio_handler.dart';
import 'services_provider.dart';

final playerProvider = StateNotifierProvider<PlayerNotifier, PlayerState>((ref) {
  return PlayerNotifier(ref.watch(audioHandlerProvider));
});

/// Posição separada do estado principal para não redesenhar a tela inteira a cada tick.
final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioHandlerProvider).positionStream;
});

class PlayerNotifier extends StateNotifier<PlayerState> {
  PlayerNotifier(this._handler) : super(const PlayerState()) {
    _subs.addAll([
      _handler.playingStream.listen((p) => state = state.copyWith(isPlaying: p)),
      _handler.durationStream.listen(
        (d) => state = state.copyWith(duration: d ?? Duration.zero),
      ),
      _handler.currentIndexStream.listen(
        (_) => state = state.copyWith(
          currentSong: _handler.currentSong,
          queue: _handler.songQueue,
        ),
      ),
      _handler.shuffleStream.listen((s) => state = state.copyWith(shuffle: s)),
      _handler.loopModeStream.listen((m) => state = state.copyWith(loopMode: m)),
    ]);
    _startWidgetActionListener();
  }

  final JaguarAudioHandler _handler;
  final List<StreamSubscription> _subs = [];
  Timer? _widgetActionTimer;

  /// Os botões do widget da tela inicial gravam a ação; aqui ela é executada.
  void _startWidgetActionListener() {
    _widgetActionTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final action = await HomeWidget.getWidgetData<String>('widget_action');
      if (action == null) return;
      await HomeWidget.saveWidgetData<String>('widget_action', null);
      switch (action) {
        case 'play_pause':
          togglePlayPause();
        case 'next':
          next();
        case 'prev':
          previous();
      }
    });
  }

  Future<void> playSong(SongModel song, List<SongModel> queue) async {
    final index = queue.indexOf(song);
    state = state.copyWith(currentSong: song, queue: queue);
    await _handler.playQueue(queue, initialIndex: index < 0 ? 0 : index);
  }

  Future<void> playAll(List<SongModel> songs, {bool shuffle = false}) async {
    if (songs.isEmpty) return;
    await _handler.playQueue(songs, shuffle: shuffle);
  }

  void togglePlayPause() => state.isPlaying ? _handler.pause() : _handler.play();
  void next() => _handler.skipToNext();
  void previous() => _handler.skipToPrevious();
  void seek(Duration position) => _handler.seek(position);
  void forward10() => _handler.seekRelative(const Duration(seconds: 10));
  void rewind10() => _handler.seekRelative(const Duration(seconds: -10));
  void playAt(int index) => _handler.skipToQueueItem(index);
  void stop() => _handler.stop();

  void toggleShuffle() => _handler.setShuffleMode(
        state.shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all,
      );

  /// Ciclo: sem repetição -> repetir todas -> repetir uma.
  void cycleRepeat() {
    final next = switch (state.loopMode) {
      LoopMode.off => AudioServiceRepeatMode.all,
      LoopMode.all => AudioServiceRepeatMode.one,
      LoopMode.one => AudioServiceRepeatMode.none,
    };
    _handler.setRepeatMode(next);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _widgetActionTimer?.cancel();
    super.dispose();
  }
}

class PlayerState {
  final SongModel? currentSong;
  final List<SongModel> queue;
  final bool isPlaying;
  final Duration duration;
  final bool shuffle;
  final LoopMode loopMode;

  const PlayerState({
    this.currentSong,
    this.queue = const [],
    this.isPlaying = false,
    this.duration = Duration.zero,
    this.shuffle = false,
    this.loopMode = LoopMode.off,
  });

  PlayerState copyWith({
    SongModel? currentSong,
    List<SongModel>? queue,
    bool? isPlaying,
    Duration? duration,
    bool? shuffle,
    LoopMode? loopMode,
  }) {
    return PlayerState(
      currentSong: currentSong ?? this.currentSong,
      queue: queue ?? this.queue,
      isPlaying: isPlaying ?? this.isPlaying,
      duration: duration ?? this.duration,
      shuffle: shuffle ?? this.shuffle,
      loopMode: loopMode ?? this.loopMode,
    );
  }
}
