import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:home_widget/home_widget.dart';
import '../../data/models/song_model.dart';

class JaguarAudioHandler extends BaseAudioHandler {
  final AudioPlayer _player = AudioPlayer();
  List<SongModel> _queue = [];
  int? _currentIndex;

  JaguarAudioHandler() {
    _init();
  }

  void _init() {
    _player.playerStateStream.listen((state) {
      _onPlayerStateChanged(state);
      _updateHomeWidget();
    });
    _player.positionStream.listen(_onPositionChanged);
    _player.durationStream.listen(_onDurationChanged);
    _player.processingStateStream.listen(_onProcessingStateChanged);
    _player.currentIndexStream.listen((index) {
      _currentIndex = index;
      _updateMediaItem();
      _updateHomeWidget();
    });
  }

  void _onPlayerStateChanged(PlayerState state) {
    playbackState.add(playbackState.value.copyWith(
      playing: state.playing,
      processingState: state.processingState == ProcessingState.completed
          ? AudioProcessingState.completed
          : AudioProcessingState.ready,
    ));
  }

  void _onPositionChanged(Duration position) {
    playbackState.add(playbackState.value.copyWith(
      updatePosition: position,
    ));
  }

  void _onDurationChanged(Duration? duration) {
    playbackState.add(playbackState.value.copyWith(
      bufferedPosition: duration ?? Duration.zero,
    ));
  }

  void _onProcessingStateChanged(ProcessingState state) {
    if (state == ProcessingState.completed) {
      _player.seek(Duration.zero);
      stop();
    }
  }

  void _updateMediaItem() {
    if (_currentIndex == null || _currentIndex! >= _queue.length) return;
    final song = _queue[_currentIndex!];
    mediaItem.add(MediaItem(
      id: song.uri,
      album: song.album,
      title: song.title,
      artist: song.artist,
      duration: song.durationDuration,
      artUri: song.albumArtPath != null ? Uri.tryParse(song.albumArtPath!) : null,
    ));
  }

  void setQueue(List<SongModel> songs) {
    _queue = songs;
    _player.setAudioSource(
      ConcatenatingAudioSource(
        children: songs
            .map((s) => AudioSource.uri(Uri.parse(s.uri), tag: s))
            .toList(),
      ),
    );
    mediaItem.add(const MediaItem(id: '', title: ''));
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> stop() async {
    await _player.stop();
    await _player.seek(Duration.zero);
  }

  @override
  Future<void> playMediaItem(MediaItem mediaItem) async {
    final index = _queue.indexWhere((s) => s.uri == mediaItem.id);
    if (index >= 0) {
      await _player.seek(Duration.zero, index: index);
      await _player.play();
    }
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
    super.setRepeatMode(repeatMode);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await _player.setShuffleModeEnabled(shuffleMode == AudioServiceShuffleMode.all);
    super.setShuffleMode(shuffleMode);
  }

  void _updateHomeWidget() {
    final song = currentSong;
    final isPlaying = _player.playing;

    HomeWidget.saveWidgetData('widget_song_title', song?.title ?? 'Nenhuma música');
    HomeWidget.saveWidgetData('widget_artist', song?.artist ?? '');
    HomeWidget.saveWidgetData('widget_is_playing', isPlaying);
    HomeWidget.updateWidget(
      androidName: 'JaguarWidgetProvider',
      iOSName: null,
    );
  }

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get playingStream => _player.playingStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  SongModel? get currentSong =>
      _currentIndex != null && _currentIndex! < _queue.length
          ? _queue[_currentIndex!]
          : null;

  List<SongModel> get songQueue => _queue;

  Future<void> dispose() async {
    await _player.dispose();
  }
}
