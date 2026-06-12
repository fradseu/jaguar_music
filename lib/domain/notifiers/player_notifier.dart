import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import '../../data/models/song_model.dart';
import '../services/audio_handler.dart';
import 'services_provider.dart';

final playerProvider =
    StateNotifierProvider<PlayerNotifier, AsyncValue<AudioHandlerState>>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return PlayerNotifier(handler);
});

class PlayerNotifier extends StateNotifier<AsyncValue<AudioHandlerState>> {
  final JaguarAudioHandler _handler;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _playingSub;
  Timer? _widgetActionTimer;

  PlayerNotifier(this._handler)
      : super(const AsyncValue.loading()) {
    _init();
    _startWidgetActionListener();
  }

  void _init() {
    _positionSub = _handler.positionStream.listen((pos) {
      state = AsyncValue.data(state.valueOrNull?.copyWith(
        position: pos,
      ) ?? AudioHandlerState());
    });

    _durationSub = _handler.durationStream.listen((dur) {
      state = AsyncValue.data(state.valueOrNull?.copyWith(
        duration: dur,
      ) ?? AudioHandlerState());
    });

    _playingSub = _handler.playingStream.listen((playing) {
      state = AsyncValue.data(state.valueOrNull?.copyWith(
        isPlaying: playing,
      ) ?? AudioHandlerState());
    });

    state = AsyncValue.data(AudioHandlerState());
  }

  void _startWidgetActionListener() {
    _widgetActionTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final action = await HomeWidget.getWidgetData<String>('widget_action');
      if (action != null) {
        switch (action) {
          case 'play_pause':
            togglePlayPause();
          case 'next':
            next();
          case 'prev':
            previous();
        }
        await HomeWidget.saveWidgetData<String>('widget_action', null);
      }
    });
  }

  void playSong(SongModel song, List<SongModel> queue) {
    _handler.setQueue(queue);
    _handler.playMediaItem(MediaItem(
      id: song.uri,
      album: song.album,
      title: song.title,
      artist: song.artist,
      duration: song.durationDuration,
    ));
    state = AsyncValue.data(state.valueOrNull?.copyWith(
      currentSong: song,
      queue: queue,
      isPlaying: true,
    ) ?? AudioHandlerState(
      currentSong: song,
      queue: queue,
      isPlaying: true,
    ));
  }

  void togglePlayPause() {
    if (state.valueOrNull?.isPlaying ?? false) {
      _handler.pause();
    } else {
      _handler.play();
    }
  }

  void next() => _handler.skipToNext();
  void previous() => _handler.skipToPrevious();
  void seek(Duration position) => _handler.seek(position);
  void stop() => _handler.stop();

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _widgetActionTimer?.cancel();
    super.dispose();
  }
}

class AudioHandlerState {
  final SongModel? currentSong;
  final List<SongModel> queue;
  final bool isPlaying;
  final Duration position;
  final Duration duration;

  AudioHandlerState({
    this.currentSong,
    this.queue = const [],
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
  });

  AudioHandlerState copyWith({
    SongModel? currentSong,
    List<SongModel>? queue,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
  }) {
    return AudioHandlerState(
      currentSong: currentSong ?? this.currentSong,
      queue: queue ?? this.queue,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
    );
  }
}
