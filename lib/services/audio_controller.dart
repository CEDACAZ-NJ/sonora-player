import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/equalizer_models.dart';
import '../models/track.dart';
import 'sonora_audio_handler.dart';

/// Fachada reactiva ligera sobre [SonoraAudioHandler] para la interfaz Flutter.
class AudioController extends ChangeNotifier {
  AudioController(this._handler) {
    _handler.onStateChanged = notifyListeners;
  }

  final SonoraAudioHandler _handler;

  Stream<Duration> get positionStream => _handler.positionStream;
  Duration get position => _handler.position;
  Duration get duration => _handler.duration;

  List<Track> get queue => _handler.activeQueue;
  int? get currentIndex => _handler.currentIndex;
  int get queueRevision => _handler.queueRevision;
  Track? get currentTrack => _handler.currentTrack;

  bool get hasTrack => currentTrack != null;
  bool get isPlaying => _handler.isPlaying;
  bool get shuffleEnabled => _handler.shuffleEnabled;
  LoopMode get loopMode => _handler.loopMode;
  double get speed => _handler.speed;
  bool get isCrossfading => _handler.isCrossfading;

  bool get hasSleepTimer => _handler.hasSleepTimer;
  Duration? get sleepRemaining => _handler.sleepRemaining;
  bool get sleepAfterCurrentTrack => _handler.sleepAfterCurrentTrack;

  bool get eqEnabled => _handler.eqEnabled;
  EqualizerPreset get eqPreset => _handler.eqPreset;
  double get eqMinDb => _handler.eqMinDb;
  double get eqMaxDb => _handler.eqMaxDb;
  bool get eqHardwareReady => _handler.eqHardwareReady;
  List<EqualizerBandData> get eqBands => _handler.eqBands;

  Future<void> playTracks(
    List<Track> tracks, {
    int initialIndex = 0,
    bool? shuffle,
  }) =>
      _handler.playTracks(tracks, initialIndex: initialIndex, shuffle: shuffle);

  Future<void> playNext(Track track) => _handler.playNext(track);

  Future<void> jumpToQueueIndex(int index) => _handler.jumpToQueueIndex(index);

  Future<void> togglePlayPause() async {
    if (!hasTrack) return;
    if (isPlaying) {
      await _handler.pause();
    } else {
      await _handler.play();
    }
  }

  Future<void> next() => _handler.skipToNext();
  Future<void> previous() => _handler.skipToPrevious();
  Future<void> seek(Duration position) => _handler.seek(position);
  Future<void> toggleShuffle() => _handler.toggleShuffle();
  Future<void> cycleLoopMode() => _handler.cycleLoopMode();
  Future<void> setSpeed(double newSpeed) => _handler.setSpeed(newSpeed);

  void setSleepTimer(Duration duration) => _handler.setSleepTimer(duration);
  void setSleepAfterCurrentTrack() => _handler.setSleepAfterCurrentTrack();
  void cancelSleepTimer() => _handler.cancelSleepTimer();

  Future<void> setEqualizerEnabled(bool enabled) =>
      _handler.setEqualizerEnabled(enabled);

  Future<void> applyEqualizerPreset(EqualizerPreset preset) =>
      _handler.applyEqualizerPreset(preset);

  Future<void> setEqualizerBandGain(int bandIndex, double gainDb) =>
      _handler.setEqualizerBandGain(bandIndex, gainDb);

  @override
  void dispose() {
    if (_handler.onStateChanged == notifyListeners) {
      _handler.onStateChanged = null;
    }
    super.dispose();
  }
}
