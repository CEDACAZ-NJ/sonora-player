import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/track.dart';
import 'settings_service.dart';

class AudioController extends ChangeNotifier {
  AudioController(this._settingsService) {
    _initPlayer();
  }

  final SettingsService _settingsService;
  final AudioPlayer _player = AudioPlayer();

  List<Track> _queue = const [];
  int? _currentIndex;
  bool _isPlaying = false;
  bool _shuffleEnabled = false;
  LoopMode _loopMode = LoopMode.off;
  double _speed = 1.0;
  Duration _duration = Duration.zero;

  // Temporizador de apagado
  Timer? _sleepTimer;
  Duration? _sleepRemaining;
  bool _sleepAfterCurrentTrack = false;

  late final StreamSubscription<bool> _playingSub;
  late final StreamSubscription<int?> _indexSub;
  late final StreamSubscription<Duration?> _durationSub;
  late final StreamSubscription<ProcessingState> _processingSub;

  AudioPlayer get player => _player;
  Stream<Duration> get positionStream => _player.positionStream;
  Duration get position => _player.position;
  Duration get duration =>
      _duration > Duration.zero ? _duration : (currentTrack?.duration ?? Duration.zero);

  List<Track> get queue => List.unmodifiable(_queue);
  int? get currentIndex => _currentIndex;
  Track? get currentTrack {
    final idx = _currentIndex;
    if (idx == null || idx < 0 || idx >= _queue.length) return null;
    return _queue[idx];
  }

  bool get hasTrack => currentTrack != null;
  bool get isPlaying => _isPlaying;
  bool get shuffleEnabled => _shuffleEnabled;
  LoopMode get loopMode => _loopMode;
  double get speed => _speed;

  bool get hasSleepTimer => _sleepRemaining != null || _sleepAfterCurrentTrack;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get sleepAfterCurrentTrack => _sleepAfterCurrentTrack;

  void _initPlayer() {
    _speed = _settingsService.playbackSpeed;
    _shuffleEnabled = _settingsService.shuffleEnabled;
    _loopMode = LoopMode.values[_settingsService.loopModeIndex.clamp(0, 2)];

    _player.setSpeed(_speed);
    _player.setShuffleModeEnabled(_shuffleEnabled);
    _player.setLoopMode(_loopMode);

    _playingSub = _player.playingStream.listen((playing) {
      if (_isPlaying != playing) {
        _isPlaying = playing;
        notifyListeners();
      }
    });

    _indexSub = _player.currentIndexStream.listen((index) {
      final previousIndex = _currentIndex;
      if (_currentIndex != index) {
        _currentIndex = index;
        if (_sleepAfterCurrentTrack &&
            previousIndex != null &&
            index != null &&
            index != previousIndex) {
          _sleepAfterCurrentTrack = false;
          _player.pause();
        }
        notifyListeners();
      }
    });

    _durationSub = _player.durationStream.listen((dur) {
      final resolved = dur ?? Duration.zero;
      if (_duration != resolved) {
        _duration = resolved;
        notifyListeners();
      }
    });

    _processingSub = _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed && _sleepAfterCurrentTrack) {
        _sleepAfterCurrentTrack = false;
        _player.pause();
        notifyListeners();
      }
    });
  }

  AudioSource _toAudioSource(Track track) {
    final uri = track.uri.startsWith('content://') || track.uri.startsWith('file://')
        ? Uri.parse(track.uri)
        : Uri.file(track.filePath);

    return AudioSource.uri(
      uri,
      tag: MediaItem(
        id: track.id.toString(),
        album: track.album,
        title: track.title,
        artist: track.artist,
        duration: track.duration,
        artUri: track.artUri,
      ),
    );
  }

  Future<void> playTracks(
    List<Track> tracks, {
    int initialIndex = 0,
    bool? shuffle,
  }) async {
    if (tracks.isEmpty) return;

    final safeIndex = initialIndex.clamp(0, tracks.length - 1);
    _queue = List<Track>.from(tracks);
    _currentIndex = safeIndex;
    _duration = _queue[safeIndex].duration;
    notifyListeners();

    final sources = _queue.map(_toAudioSource).toList(growable: false);

    try {
      if (shuffle != null && shuffle != _shuffleEnabled) {
        _shuffleEnabled = shuffle;
        await _player.setShuffleModeEnabled(_shuffleEnabled);
        await _settingsService.saveShuffleEnabled(_shuffleEnabled);
      }

      await _player.setAudioSources(
        sources,
        initialIndex: safeIndex,
        initialPosition: Duration.zero,
      );

      if (_shuffleEnabled) {
        await _player.shuffle();
      }

      await _player.setSpeed(_speed);
      await _player.setLoopMode(_loopMode);
      await _player.play();
    } catch (e) {
      debugPrint('Sonora AudioController error: $e');
    }
  }

  Future<void> playNext(Track track) async {
    if (_queue.isEmpty || _currentIndex == null) {
      await playTracks([track]);
      return;
    }

    final insertAt = (_currentIndex! + 1).clamp(0, _queue.length);
    final updated = List<Track>.from(_queue)..insert(insertAt, track);
    _queue = updated;

    try {
      await _player.insertAudioSource(insertAt, _toAudioSource(track));
    } catch (e) {
      debugPrint('No se pudo insertar en cola: $e');
    }
    notifyListeners();
  }

  Future<void> jumpToQueueIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await _player.seek(Duration.zero, index: index);
    if (!_player.playing) {
      await _player.play();
    }
  }

  Future<void> togglePlayPause() async {
    if (!hasTrack) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero, index: 0);
      }
      await _player.play();
    }
  }

  Future<void> next() async {
    if (!hasTrack) return;
    if (_player.hasNext) {
      await _player.seekToNext();
    } else if (_queue.isNotEmpty) {
      await _player.seek(Duration.zero, index: 0);
    }
    if (!_player.playing) {
      await _player.play();
    }
  }

  Future<void> previous() async {
    if (!hasTrack) return;
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero);
    }
    if (!_player.playing) {
      await _player.play();
    }
  }

  Future<void> seek(Duration position) async {
    final max = duration;
    final clamped = position < Duration.zero
        ? Duration.zero
        : (max > Duration.zero && position > max ? max : position);
    await _player.seek(clamped);
  }

  Future<void> toggleShuffle() async {
    _shuffleEnabled = !_shuffleEnabled;
    await _player.setShuffleModeEnabled(_shuffleEnabled);
    if (_shuffleEnabled) {
      await _player.shuffle();
    }
    await _settingsService.saveShuffleEnabled(_shuffleEnabled);
    notifyListeners();
  }

  Future<void> cycleLoopMode() async {
    _loopMode = switch (_loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await _player.setLoopMode(_loopMode);
    await _settingsService.saveLoopModeIndex(_loopMode.index);
    notifyListeners();
  }

  Future<void> setSpeed(double newSpeed) async {
    _speed = newSpeed.clamp(0.5, 2.0);
    await _player.setSpeed(_speed);
    await _settingsService.savePlaybackSpeed(_speed);
    notifyListeners();
  }

  // --- Temporizador de apagado ---
  void setSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    _sleepAfterCurrentTrack = false;
    _sleepRemaining = duration;
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = _sleepRemaining;
      if (current == null || current.inSeconds <= 1) {
        timer.cancel();
        _sleepTimer = null;
        _sleepRemaining = null;
        _player.pause();
        notifyListeners();
      } else {
        _sleepRemaining = Duration(seconds: current.inSeconds - 1);
        notifyListeners();
      }
    });
  }

  void setSleepAfterCurrentTrack() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepRemaining = null;
    _sleepAfterCurrentTrack = true;
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepRemaining = null;
    _sleepAfterCurrentTrack = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _playingSub.cancel();
    _indexSub.cancel();
    _durationSub.cancel();
    _processingSub.cancel();
    _player.dispose();
    super.dispose();
  }
}
