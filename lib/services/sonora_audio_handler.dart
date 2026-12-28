import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/equalizer_models.dart';
import '../models/track.dart';
import 'artwork_cache_service.dart';
import 'settings_service.dart';

/// Manejador nativo de `audio_service` para Sonora:
/// - Reproducción estable en segundo plano, notificación y pantalla de bloqueo.
/// - Doble deck de `just_audio` para Crossfade real (0–14 s) sin conflictos de foco.
/// - `AndroidEqualizer` sincronizado en ambos decks.
/// - Cola dinámica en vivo sincronizada con Aleatorio (sin cortar el audio actual).
class SonoraAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  SonoraAudioHandler({
    required this.settingsService,
    required this.artworkCacheService,
  });

  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;

  final AndroidEqualizer _eqA = AndroidEqualizer();
  final AndroidEqualizer _eqB = AndroidEqualizer();

  late final AudioPlayer _deckA;
  late final AudioPlayer _deckB;

  bool _activeIsA = true;
  bool _initialized = false;

  // Cola dinámica (orden original vs orden activo visible)
  List<Track> _originalQueue = const [];
  List<Track> _activeQueue = const [];
  int? _currentIndex;
  int _queueRevision = 0;

  bool _isPlaying = false;
  bool _shuffleEnabled = false;
  LoopMode _loopMode = LoopMode.off;
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  ProcessingState _processingState = ProcessingState.idle;

  // Crossfade
  bool _isCrossfading = false;
  Timer? _crossfadeTimer;
  bool _autoAdvancing = false;

  // Temporizador de apagado
  Timer? _sleepTimer;
  Duration? _sleepRemaining;
  bool _sleepAfterCurrentTrack = false;

  // Ecualizador
  bool _eqEnabled = false;
  EqualizerPreset _eqPreset = EqualizerPreset.flat;
  double _eqMinDb = -15.0;
  double _eqMaxDb = 15.0;
  bool _eqHardwareReady = false;
  List<EqualizerBandData> _eqBands = const [
    EqualizerBandData(index: 0, centerFrequencyHz: 60, gainDb: 0),
    EqualizerBandData(index: 1, centerFrequencyHz: 230, gainDb: 0),
    EqualizerBandData(index: 2, centerFrequencyHz: 910, gainDb: 0),
    EqualizerBandData(index: 3, centerFrequencyHz: 3600, gainDb: 0),
    EqualizerBandData(index: 4, centerFrequencyHz: 14000, gainDb: 0),
  ];

  // Streams internos y callbacks hacia AudioController
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final List<StreamSubscription<dynamic>> _subs = [];
  AudioSession? _audioSession;
  bool _resumeAfterInterruption = false;

  VoidCallback? onStateChanged;

  AudioPlayer get _activeDeck => _activeIsA ? _deckA : _deckB;
  AudioPlayer get _standbyDeck => _activeIsA ? _deckB : _deckA;
  AndroidEqualizer get _activeEq => _activeIsA ? _eqA : _eqB;
  AndroidEqualizer get _standbyEq => _activeIsA ? _eqB : _eqA;

  Stream<Duration> get positionStream => _positionController.stream;
  Duration get position => _position;
  Duration get duration =>
      _duration > Duration.zero ? _duration : (currentTrack?.duration ?? Duration.zero);

  List<Track> get activeQueue => List.unmodifiable(_activeQueue);
  List<Track> get originalQueue => List.unmodifiable(_originalQueue);
  int? get currentIndex => _currentIndex;
  int get queueRevision => _queueRevision;
  Track? get currentTrack {
    final idx = _currentIndex;
    if (idx == null || idx < 0 || idx >= _activeQueue.length) return null;
    return _activeQueue[idx];
  }

  bool get isPlaying => _isPlaying;
  bool get shuffleEnabled => _shuffleEnabled;
  LoopMode get loopMode => _loopMode;
  double get speed => _speed;
  bool get isCrossfading => _isCrossfading;

  bool get hasSleepTimer => _sleepRemaining != null || _sleepAfterCurrentTrack;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get sleepAfterCurrentTrack => _sleepAfterCurrentTrack;

  bool get eqEnabled => _eqEnabled;
  EqualizerPreset get eqPreset => _eqPreset;
  double get eqMinDb => _eqMinDb;
  double get eqMaxDb => _eqMaxDb;
  bool get eqHardwareReady => _eqHardwareReady;
  List<EqualizerBandData> get eqBands => List.unmodifiable(_eqBands);

  /// Genera un nuevo orden aleatorio manteniendo [current] en el índice 0.
  static List<Track> buildShuffledQueue(
    List<Track> original,
    Track current, [
    Random? random,
  ]) {
    final rng = random ?? Random();
    final others = original.where((t) => t.id != current.id).toList();
    others.shuffle(rng);
    return <Track>[current, ...others];
  }

  Future<void> initEngine() async {
    if (_initialized) return;
    _initialized = true;

    _deckA = AudioPlayer(
      handleInterruptions: false,
      handleAudioSessionActivation: false,
      audioPipeline: AudioPipeline(androidAudioEffects: [_eqA]),
    );
    _deckB = AudioPlayer(
      handleInterruptions: false,
      handleAudioSessionActivation: false,
      audioPipeline: AudioPipeline(androidAudioEffects: [_eqB]),
    );

    // Cargar preferencias guardadas
    _speed = settingsService.playbackSpeed;
    _shuffleEnabled = settingsService.shuffleEnabled;
    _loopMode = LoopMode.values[settingsService.loopModeIndex.clamp(0, 2)];
    _eqEnabled = settingsService.equalizerEnabled;
    _eqPreset = settingsService.equalizerPreset;
    _applySavedBandGainsToModel(settingsService.equalizerBandGains);

    // Configurar sesión de audio única para ambos decks (sin peleas de foco)
    try {
      _audioSession = await AudioSession.instance;
      await _audioSession!.configure(const AudioSessionConfiguration.music());

      _subs.add(
        _audioSession!.becomingNoisyEventStream.listen((_) {
          if (_isPlaying) pause();
        }),
      );

      _subs.add(
        _audioSession!.interruptionEventStream.listen((event) {
          if (event.begin) {
            switch (event.type) {
              case AudioInterruptionType.duck:
                _activeDeck.setVolume(0.35);
              case AudioInterruptionType.pause:
              case AudioInterruptionType.unknown:
                _resumeAfterInterruption = _isPlaying;
                if (_isPlaying) pause();
            }
          } else {
            switch (event.type) {
              case AudioInterruptionType.duck:
                if (!_isCrossfading) _activeDeck.setVolume(1.0);
              case AudioInterruptionType.pause:
                if (_resumeAfterInterruption) {
                  _resumeAfterInterruption = false;
                  play();
                }
              case AudioInterruptionType.unknown:
                _resumeAfterInterruption = false;
            }
          }
        }),
      );
    } catch (e) {
      debugPrint('AudioSession init warning: $e');
    }

    _attachDeckListeners(_deckA, isDeckA: true);
    _attachDeckListeners(_deckB, isDeckA: false);
    _broadcastPlaybackState();
  }

  void _applySavedBandGainsToModel(List<double> saved) {
    if (saved.isEmpty) return;
    final updated = <EqualizerBandData>[];
    for (int i = 0; i < _eqBands.length; i++) {
      final gain = i < saved.length ? saved[i] : 0.0;
      updated.add(_eqBands[i].copyWith(gainDb: gain.clamp(_eqMinDb, _eqMaxDb)));
    }
    _eqBands = updated;
  }

  void _attachDeckListeners(AudioPlayer deck, {required bool isDeckA}) {
    _subs.add(
      deck.playingStream.listen((playing) {
        if (_activeIsA != isDeckA) return;
        if (_isPlaying != playing) {
          _isPlaying = playing;
          _broadcastPlaybackState();
          _notify();
        }
      }),
    );

    _subs.add(
      deck.durationStream.listen((dur) {
        if (_activeIsA != isDeckA) return;
        final resolved = dur ?? Duration.zero;
        if (_duration != resolved) {
          _duration = resolved;
          _broadcastPlaybackState();
          _notify();
        }
      }),
    );

    _subs.add(
      deck.positionStream.listen((pos) {
        if (_activeIsA != isDeckA) return;
        _position = pos;
        _positionController.add(pos);
        _checkCrossfadeTrigger(pos);
      }),
    );

    _subs.add(
      deck.processingStateStream.listen((state) {
        if (_activeIsA != isDeckA) return;
        _processingState = state;
        _broadcastPlaybackState();
        if (state == ProcessingState.completed) {
          _onActiveTrackCompleted();
        }
      }),
    );
  }

  AudioSource _toAudioSource(Track track) {
    final uri = track.uri.startsWith('content://') || track.uri.startsWith('file://')
        ? Uri.parse(track.uri)
        : Uri.file(track.filePath);
    return AudioSource.uri(uri);
  }

  MediaItem _toMediaItem(Track track, {File? cachedArtFile}) {
    final Uri? artUri = cachedArtFile != null
        ? Uri.file(cachedArtFile.path)
        : track.artUri;

    return MediaItem(
      id: track.id.toString(),
      album: track.album,
      title: track.title,
      artist: track.artist,
      duration: track.duration,
      artUri: artUri,
    );
  }

  Future<void> playTracks(
    List<Track> tracks, {
    int initialIndex = 0,
    bool? shuffle,
  }) async {
    if (tracks.isEmpty) return;

    final safeIdx = initialIndex.clamp(0, tracks.length - 1);
    final chosenTrack = tracks[safeIdx];

    if (shuffle != null && shuffle != _shuffleEnabled) {
      _shuffleEnabled = shuffle;
      await settingsService.saveShuffleEnabled(_shuffleEnabled);
    }

    _originalQueue = List<Track>.from(tracks);
    if (_shuffleEnabled) {
      _activeQueue = buildShuffledQueue(_originalQueue, chosenTrack);
      _currentIndex = 0;
    } else {
      _activeQueue = List<Track>.from(_originalQueue);
      _currentIndex = safeIdx;
    }
    _queueRevision++;

    _publishAudioServiceQueue();
    await _loadAndPlayIndex(_currentIndex!, autoPlay: true);
  }

  Future<void> _loadAndPlayIndex(
    int index, {
    required bool autoPlay,
  }) async {
    if (index < 0 || index >= _activeQueue.length) return;
    await _cancelCrossfade(stopStandby: true);

    _currentIndex = index;
    final track = _activeQueue[index];
    _duration = track.duration;
    _position = Duration.zero;
    _positionController.add(Duration.zero);

    // Publicar MediaItem inmediatamente (usando portada cacheada si existe)
    final immediateFile = artworkCacheService.peekArtworkFile(track);
    mediaItem.add(_toMediaItem(track, cachedArtFile: immediateFile));
    _notify();

    // Extraer/cachear portada local para la notificación y pantalla de bloqueo
    unawaited(_refreshNotificationArtwork(track));

    try {
      await _audioSession?.setActive(true);
      await _activeDeck.setVolume(1.0);
      await _activeDeck.setSpeed(_speed);
      await _activeDeck.setAudioSource(_toAudioSource(track));
      await _syncEqualizerToDeck(_activeEq);

      if (autoPlay) {
        await _activeDeck.play();
      }
      _broadcastPlaybackState();
      _notify();
    } catch (e) {
      debugPrint('SonoraAudioHandler load error: $e');
    }
  }

  Future<void> _refreshNotificationArtwork(Track track) async {
    final artFile = await artworkCacheService.getArtworkFile(track);
    if (currentTrack?.id != track.id) return;
    if (artFile != null) {
      mediaItem.add(_toMediaItem(track, cachedArtFile: artFile));
    }
  }

  // --- Cola dinámica sincronizada con Aleatorio ---
  Future<void> toggleShuffle() async {
    _shuffleEnabled = !_shuffleEnabled;
    await settingsService.saveShuffleEnabled(_shuffleEnabled);

    final current = currentTrack;
    if (current != null && _originalQueue.isNotEmpty) {
      if (_shuffleEnabled) {
        // Nuevo orden aleatorio cada vez que se activa, conservando pista actual en 0
        _activeQueue = buildShuffledQueue(_originalQueue, current);
        _currentIndex = 0;
      } else {
        // Restaura orden original conservando la canción actual en su posición exacta
        _activeQueue = List<Track>.from(_originalQueue);
        final restoredIdx = _activeQueue.indexWhere((t) => t.id == current.id);
        _currentIndex = restoredIdx >= 0 ? restoredIdx : 0;
      }
      _queueRevision++;
      _publishAudioServiceQueue();
    }

    _broadcastPlaybackState();
    _notify();
  }

  Future<void> playNext(Track track) async {
    if (_activeQueue.isEmpty || _currentIndex == null) {
      await playTracks([track]);
      return;
    }
    final insertAt = (_currentIndex! + 1).clamp(0, _activeQueue.length);
    final updated = List<Track>.from(_activeQueue)..insert(insertAt, track);
    _activeQueue = updated;

    if (!_originalQueue.any((t) => t.id == track.id)) {
      _originalQueue = [..._originalQueue, track];
    }

    _queueRevision++;
    _publishAudioServiceQueue();
    _notify();
  }

  Future<void> jumpToQueueIndex(int index) async {
    if (index < 0 || index >= _activeQueue.length) return;
    if (index == _currentIndex && _isPlaying) return;
    await _loadAndPlayIndex(index, autoPlay: true);
  }

  // --- Crossfade real de doble deck (0–14 s) ---
  void _checkCrossfadeTrigger(Duration pos) {
    if (!_isPlaying || _isCrossfading || _autoAdvancing) return;
    final configuredSec = settingsService.settings.crossfadeSeconds;
    if (configuredSec <= 0) return;
    if (_sleepAfterCurrentTrack) return;
    if (_loopMode == LoopMode.one) return;

    final dur = _duration;
    if (dur.inSeconds < 6) return;

    final effectiveFadeSec = min(configuredSec, max(1, dur.inSeconds ~/ 3));
    final remainingMs = dur.inMilliseconds - pos.inMilliseconds;
    if (remainingMs <= 0 || remainingMs > effectiveFadeSec * 1000) return;

    final nextIdx = _nextIndexForAutoAdvance();
    if (nextIdx == null) return;

    unawaited(_startCrossfadeTo(nextIdx, remainingMs));
  }

  Future<void> _startCrossfadeTo(int nextIndex, int fadeDurationMs) async {
    if (_isCrossfading) return;
    _isCrossfading = true;

    final outgoingDeck = _activeDeck;
    final incomingDeck = _standbyDeck;
    final incomingEq = _standbyEq;
    final nextTrack = _activeQueue[nextIndex];

    try {
      await incomingDeck.stop();
      await incomingDeck.setVolume(0.0);
      await incomingDeck.setSpeed(_speed);
      await incomingDeck.setAudioSource(_toAudioSource(nextTrack));
      await _syncEqualizerToDeck(incomingEq);

      // Si el usuario pausó o cambió de pista mientras preparábamos, abortar limpiamente
      if (!_isCrossfading || !_isPlaying) {
        await incomingDeck.stop();
        _isCrossfading = false;
        return;
      }

      // Intercambiar deck activo hacia la pista entrante
      _activeIsA = !_activeIsA;
      _currentIndex = nextIndex;
      _duration = nextTrack.duration;
      _position = Duration.zero;
      _positionController.add(Duration.zero);

      final cachedArt = artworkCacheService.peekArtworkFile(nextTrack);
      mediaItem.add(_toMediaItem(nextTrack, cachedArtFile: cachedArt));
      unawaited(_refreshNotificationArtwork(nextTrack));

      unawaited(incomingDeck.play());
      _broadcastPlaybackState();
      _notify();

      final totalMs = fadeDurationMs.clamp(600, 14000);
      const stepMs = 50;
      int elapsedMs = 0;

      _crossfadeTimer?.cancel();
      _crossfadeTimer = Timer.periodic(
        const Duration(milliseconds: stepMs),
        (timer) {
          elapsedMs += stepMs;
          final t = (elapsedMs / totalMs).clamp(0.0, 1.0);
          // Curva equal-power suave (evita caída de volumen en el punto medio)
          final fadeOut = cos(t * pi / 2.0).clamp(0.0, 1.0);
          final fadeIn = sin(t * pi / 2.0).clamp(0.0, 1.0);

          outgoingDeck.setVolume(fadeOut);
          incomingDeck.setVolume(fadeIn);

          if (t >= 1.0) {
            timer.cancel();
            _crossfadeTimer = null;
            _isCrossfading = false;
            unawaited(outgoingDeck.stop());
            outgoingDeck.setVolume(1.0);
            incomingDeck.setVolume(1.0);
            _notify();
          }
        },
      );
    } catch (e) {
      debugPrint('Crossfade error: $e');
      _isCrossfading = false;
      await incomingDeck.stop();
      await outgoingDeck.setVolume(1.0);
    }
  }

  Future<void> _cancelCrossfade({bool stopStandby = true}) async {
    _crossfadeTimer?.cancel();
    _crossfadeTimer = null;
    if (_isCrossfading) {
      _isCrossfading = false;
    }
    if (stopStandby) {
      try {
        await _standbyDeck.stop();
        await _standbyDeck.setVolume(1.0);
      } catch (_) {}
    }
    try {
      await _activeDeck.setVolume(1.0);
    } catch (_) {}
  }

  int? _nextIndexForAutoAdvance() {
    if (_activeQueue.isEmpty || _currentIndex == null) return null;
    if (_loopMode == LoopMode.one) return _currentIndex;
    if (_currentIndex! + 1 < _activeQueue.length) return _currentIndex! + 1;
    if (_loopMode == LoopMode.all) return 0;
    return null;
  }

  Future<void> _onActiveTrackCompleted() async {
    if (_autoAdvancing || _isCrossfading) return;
    _autoAdvancing = true;
    try {
      if (_sleepAfterCurrentTrack) {
        _sleepAfterCurrentTrack = false;
        await _activeDeck.pause();
        await _activeDeck.seek(Duration.zero);
        _broadcastPlaybackState();
        _notify();
        return;
      }

      if (_loopMode == LoopMode.one) {
        await _activeDeck.seek(Duration.zero);
        await _activeDeck.play();
        return;
      }

      final nextIdx = _nextIndexForAutoAdvance();
      if (nextIdx != null) {
        await _loadAndPlayIndex(nextIdx, autoPlay: true);
      } else {
        await _activeDeck.pause();
        await _activeDeck.seek(Duration.zero);
        _broadcastPlaybackState();
        _notify();
      }
    } finally {
      _autoAdvancing = false;
    }
  }

  // --- Controles estándar de BaseAudioHandler (UI + Notificación + Lock Screen) ---
  @override
  Future<void> play() async {
    if (currentTrack == null) return;
    await _audioSession?.setActive(true);
    if (_processingState == ProcessingState.completed) {
      await _activeDeck.seek(Duration.zero);
    }
    await _activeDeck.play();
    _broadcastPlaybackState();
    _notify();
  }

  @override
  Future<void> pause() async {
    await _cancelCrossfade(stopStandby: true);
    await _activeDeck.pause();
    _broadcastPlaybackState();
    _notify();
  }

  @override
  Future<void> stop() async {
    await _cancelCrossfade(stopStandby: true);
    await _activeDeck.stop();
    await _audioSession?.setActive(false);
    _broadcastPlaybackState();
    _notify();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    final maxDur = duration;
    final clamped = position < Duration.zero
        ? Duration.zero
        : (maxDur > Duration.zero && position > maxDur ? maxDur : position);
    await _activeDeck.seek(clamped);
    _position = clamped;
    _positionController.add(clamped);
    _broadcastPlaybackState();
  }

  @override
  Future<void> skipToNext() async {
    if (_activeQueue.isEmpty || _currentIndex == null) return;
    final nextIdx = (_currentIndex! + 1) < _activeQueue.length
        ? _currentIndex! + 1
        : 0;
    await _loadAndPlayIndex(nextIdx, autoPlay: true);
  }

  @override
  Future<void> skipToPrevious() async {
    if (_activeQueue.isEmpty || _currentIndex == null) return;
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    final prevIdx = _currentIndex! > 0
        ? _currentIndex! - 1
        : (_loopMode == LoopMode.all ? _activeQueue.length - 1 : 0);
    if (prevIdx == _currentIndex) {
      await seek(Duration.zero);
    } else {
      await _loadAndPlayIndex(prevIdx, autoPlay: true);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) => jumpToQueueIndex(index);

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.5, 2.0);
    await _activeDeck.setSpeed(_speed);
    if (_isCrossfading) {
      await _standbyDeck.setSpeed(_speed);
    }
    await settingsService.savePlaybackSpeed(_speed);
    _broadcastPlaybackState();
    _notify();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final wantShuffle = shuffleMode != AudioServiceShuffleMode.none;
    if (wantShuffle != _shuffleEnabled) {
      await toggleShuffle();
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    _loopMode = switch (repeatMode) {
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => LoopMode.all,
      AudioServiceRepeatMode.none => LoopMode.off,
    };
    await settingsService.saveLoopModeIndex(_loopMode.index);
    _broadcastPlaybackState();
    _notify();
  }

  Future<void> cycleLoopMode() async {
    _loopMode = switch (_loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await settingsService.saveLoopModeIndex(_loopMode.index);
    _broadcastPlaybackState();
    _notify();
  }

  // --- Temporizador de apagado ---
  void setSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    _sleepAfterCurrentTrack = false;
    _sleepRemaining = duration;
    _notify();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = _sleepRemaining;
      if (current == null || current.inSeconds <= 1) {
        timer.cancel();
        _sleepTimer = null;
        _sleepRemaining = null;
        unawaited(pause());
        _notify();
      } else {
        _sleepRemaining = Duration(seconds: current.inSeconds - 1);
        _notify();
      }
    });
  }

  void setSleepAfterCurrentTrack() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepRemaining = null;
    _sleepAfterCurrentTrack = true;
    _notify();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepRemaining = null;
    _sleepAfterCurrentTrack = false;
    _notify();
  }

  // --- Ecualizador nativo de 5 bandas ---
  Future<void> _syncEqualizerToDeck(AndroidEqualizer eq) async {
    if (!Platform.isAndroid) return;
    try {
      await eq.setEnabled(_eqEnabled);
      final params = await eq.parameters.timeout(const Duration(seconds: 2));
      _eqMinDb = params.minDecibels;
      _eqMaxDb = params.maxDecibels;
      _eqHardwareReady = true;

      final hwBands = params.bands;
      if (hwBands.isNotEmpty) {
        final targetGains = _eqPreset == EqualizerPreset.custom
            ? settingsService.equalizerBandGains
            : _eqPreset.gainsInDecibels(
                bandCount: hwBands.length,
                minDb: _eqMinDb,
                maxDb: _eqMaxDb,
              );

        final nextModel = <EqualizerBandData>[];
        for (int i = 0; i < hwBands.length; i++) {
          final desired = (i < targetGains.length ? targetGains[i] : 0.0)
              .clamp(_eqMinDb, _eqMaxDb);
          await hwBands[i].setGain(desired);
          nextModel.add(
            EqualizerBandData(
              index: i,
              centerFrequencyHz: hwBands[i].centerFrequency,
              gainDb: desired,
            ),
          );
        }
        _eqBands = nextModel;
        _notify();
      }
    } catch (e) {
      debugPrint('Equalizer sync info: $e');
    }
  }

  Future<void> setEqualizerEnabled(bool enabled) async {
    _eqEnabled = enabled;
    await settingsService.saveEqualizerState(
      enabled: _eqEnabled,
      preset: _eqPreset,
      bandGains: _eqBands.map((b) => b.gainDb).toList(growable: false),
    );
    await _applyEqToBothDecks();
    _notify();
  }

  Future<void> applyEqualizerPreset(EqualizerPreset preset) async {
    _eqPreset = preset;
    if (preset != EqualizerPreset.custom) {
      final gains = preset.gainsInDecibels(
        bandCount: _eqBands.length,
        minDb: _eqMinDb,
        maxDb: _eqMaxDb,
      );
      _eqBands = [
        for (int i = 0; i < _eqBands.length; i++)
          _eqBands[i].copyWith(gainDb: gains[i]),
      ];
    }
    await settingsService.saveEqualizerState(
      enabled: _eqEnabled,
      preset: _eqPreset,
      bandGains: _eqBands.map((b) => b.gainDb).toList(growable: false),
    );
    await _applyEqToBothDecks();
    _notify();
  }

  Future<void> setEqualizerBandGain(int bandIndex, double gainDb) async {
    if (bandIndex < 0 || bandIndex >= _eqBands.length) return;
    final clamped = gainDb.clamp(_eqMinDb, _eqMaxDb);
    _eqPreset = EqualizerPreset.custom;
    _eqBands = [
      for (int i = 0; i < _eqBands.length; i++)
        i == bandIndex ? _eqBands[i].copyWith(gainDb: clamped) : _eqBands[i],
    ];
    await settingsService.saveEqualizerState(
      enabled: _eqEnabled,
      preset: _eqPreset,
      bandGains: _eqBands.map((b) => b.gainDb).toList(growable: false),
    );
    await _applyEqToBothDecks();
    _notify();
  }

  Future<void> _applyEqToBothDecks() async {
    if (!Platform.isAndroid) return;
    for (final eq in [_activeEq, _standbyEq]) {
      try {
        await eq.setEnabled(_eqEnabled);
        final params = await eq.parameters.timeout(const Duration(milliseconds: 400));
        for (int i = 0; i < params.bands.length && i < _eqBands.length; i++) {
          await params.bands[i].setGain(
            _eqBands[i].gainDb.clamp(params.minDecibels, params.maxDecibels),
          );
        }
      } catch (_) {
        // El deck inactivo aún puede no tener sesión de audio abierta; se sincronizará al cargar.
      }
    }
  }

  // --- Publicación de estado hacia AudioService ---
  void _publishAudioServiceQueue() {
    // Limitamos la cola publicada a la notificación del SO a 150 ítems para ahorrar memoria IPC
    final limited = _activeQueue.take(150).map((t) {
      final art = artworkCacheService.peekArtworkFile(t);
      return _toMediaItem(t, cachedArtFile: art);
    }).toList(growable: false);
    queue.add(limited);
  }

  void _broadcastPlaybackState() {
    final mappedProcessing = switch (_processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          _isPlaying ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: mappedProcessing,
        playing: _isPlaying,
        updatePosition: _position,
        bufferedPosition: _duration,
        speed: _speed,
        queueIndex: _currentIndex,
        shuffleMode: _shuffleEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
        repeatMode: switch (_loopMode) {
          LoopMode.off => AudioServiceRepeatMode.none,
          LoopMode.all => AudioServiceRepeatMode.all,
          LoopMode.one => AudioServiceRepeatMode.one,
        },
      ),
    );
  }

  void _notify() => onStateChanged?.call();

  Future<void> disposeEngine() async {
    _sleepTimer?.cancel();
    _crossfadeTimer?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    await _positionController.close();
    await _deckA.dispose();
    await _deckB.dispose();
  }
}
