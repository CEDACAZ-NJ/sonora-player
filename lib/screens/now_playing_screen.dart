import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/utils/formatters.dart';
import '../models/now_playing_style.dart';
import '../models/track.dart';
import '../services/artwork_cache_service.dart';
import '../services/audio_controller.dart';
import '../services/lyrics_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork_backdrop.dart';
import '../widgets/lyrics_sheet.dart';
import '../widgets/playlist_sheets.dart';
import '../widgets/track_artwork.dart';
import 'equalizer_screen.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({
    super.key,
    required this.audioController,
    required this.settingsService,
    required this.artworkCacheService,
    required this.lyricsService,
  });

  final AudioController audioController;
  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;
  final LyricsService lyricsService;

  static Future<void> open(
    BuildContext context, {
    required AudioController audioController,
    required SettingsService settingsService,
    required ArtworkCacheService artworkCacheService,
    required LyricsService lyricsService,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) => NowPlayingScreen(
          audioController: audioController,
          settingsService: settingsService,
          artworkCacheService: artworkCacheService,
          lyricsService: lyricsService,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.12),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _vinylController;

  double? _draggingMs;
  bool _isSyncingPage = false;
  int _lastSyncedIndex = -1;
  int _lastQueueRevision = -1;

  @override
  void initState() {
    super.initState();
    final initial = widget.audioController.currentIndex ?? 0;
    _lastSyncedIndex = initial;
    _lastQueueRevision = widget.audioController.queueRevision;
    _pageController = PageController(initialPage: initial);

    _vinylController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );
    if (widget.audioController.isPlaying) {
      _vinylController.repeat();
    }

    widget.audioController.addListener(_onAudioChanged);
  }

  void _onAudioChanged() {
    final ctrl = widget.audioController;
    // Sincronizar giro suave del vinilo (se pausa exactamente donde quedó)
    if (ctrl.isPlaying) {
      if (!_vinylController.isAnimating) _vinylController.repeat();
    } else {
      if (_vinylController.isAnimating) _vinylController.stop();
    }

    // Sincronizar PageView con cambios externos de índice o cola (Shuffle/Next/Prev/Cola)
    final targetIndex = ctrl.currentIndex;
    final rev = ctrl.queueRevision;
    if (targetIndex == null) return;

    final queueChanged = rev != _lastQueueRevision;
    final indexChanged = targetIndex != _lastSyncedIndex;
    if (!queueChanged && !indexChanged) return;

    _lastQueueRevision = rev;
    _lastSyncedIndex = targetIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      final currentPage = _pageController.page?.round();
      if (currentPage == targetIndex) return;

      _isSyncingPage = true;
      final delta =
          currentPage == null ? 99 : (currentPage - targetIndex).abs();
      if (queueChanged || delta > 1) {
        _pageController.jumpToPage(targetIndex);
        _isSyncingPage = false;
      } else {
        _pageController
            .animateToPage(
              targetIndex,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() => _isSyncingPage = false);
      }
    });
  }

  @override
  void dispose() {
    widget.audioController.removeListener(_onAudioChanged);
    _pageController.dispose();
    _vinylController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.audioController,
        widget.settingsService,
        widget.artworkCacheService,
      ]),
      builder: (context, _) {
        final ctrl = widget.audioController;
        final track = ctrl.currentTrack;
        if (track == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('No hay ninguna canción activa')),
          );
        }

        final baseTheme = Theme.of(context);
        final settings = widget.settingsService.settings;
        final useArtColors = settings.artworkDynamicColorsEnabled;

        if (useArtColors) {
          widget.artworkCacheService.warmTrack(track, baseTheme.brightness);
        }

        final artFile = useArtColors
            ? widget.artworkCacheService.peekArtworkFile(track)
            : null;
        final artScheme = useArtColors
            ? widget.artworkCacheService
                .peekColorScheme(track, baseTheme.brightness)
            : null;

        final effectiveTheme =
            SonoraTheme.applyArtworkAccent(baseTheme, artScheme);
        final tokens = SonoraThemeExtension.of(context);
        final isFav = widget.settingsService.isFavorite(track.id);
        final style = settings.nowPlayingStyle;

        return AnimatedTheme(
          data: effectiveTheme,
          duration: const Duration(milliseconds: 300),
          child: Builder(
            builder: (themedCtx) {
              final theme = Theme.of(themedCtx);
              final accent = theme.colorScheme.primary;
              final onAccent = theme.colorScheme.onPrimary;
              final queue = ctrl.queue;

              return GestureDetector(
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 420) {
                    Navigator.of(context).maybePop();
                  }
                },
                child: Scaffold(
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      ArtworkBackdrop(
                        artworkFile: artFile,
                        enabled: useArtColors,
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              const SizedBox(height: 6),
                              // Cabecera limpia con botón discreto de estilo
                              _buildTopBar(
                                context: themedCtx,
                                theme: theme,
                                track: track,
                                style: style,
                              ),

                              // Zona de carátula deslizable (PageView sincronizado)
                              Expanded(
                                child: PageView.builder(
                                  controller: _pageController,
                                  itemCount: queue.length,
                                  onPageChanged: (page) {
                                    if (_isSyncingPage) return;
                                    _lastSyncedIndex = page;
                                    ctrl.jumpToQueueIndex(page);
                                  },
                                  itemBuilder: (context, index) {
                                    final item = queue[index];
                                    final isCurrentPage =
                                        index == ctrl.currentIndex;
                                    return _buildArtworkPage(
                                      item: item,
                                      isCurrentPage: isCurrentPage,
                                      style: style,
                                      theme: theme,
                                      tokens: tokens,
                                    );
                                  },
                                ),
                              ),

                              // Indicador sutil de estilo / deslizar cuando hay >1 pista
                              if (queue.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(
                                    '${(ctrl.currentIndex ?? 0) + 1} / ${queue.length}',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontSize: 11.5,
                                      color: tokens.textSecondary
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),

                              // Bloque de controles (flotante en modo inmersivo)
                              _buildControlsContainer(
                                style: style,
                                tokens: tokens,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Título, artista y favorito
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                track.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.headlineMedium
                                                    ?.copyWith(fontSize: 21),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                track.artist,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodyLarge
                                                    ?.copyWith(
                                                  color: tokens.textSecondary,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          onPressed: () => widget
                                              .settingsService
                                              .toggleFavorite(track.id),
                                          icon: Icon(
                                            isFav
                                                ? Icons.favorite_rounded
                                                : Icons.favorite_border_rounded,
                                            color: isFav
                                                ? accent
                                                : tokens.textSecondary,
                                            size: 26,
                                          ),
                                          tooltip: isFav
                                              ? 'Quitar de Favoritas'
                                              : 'Marcar como favorita',
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    // Barra de progreso interactiva
                                    StreamBuilder<Duration>(
                                      stream: ctrl.positionStream,
                                      initialData: ctrl.position,
                                      builder: (context, snapshot) {
                                        final totalMs = ctrl
                                            .duration.inMilliseconds
                                            .clamp(1, 1 << 31)
                                            .toDouble();
                                        final currentMs = (_draggingMs ??
                                                (snapshot.data ?? Duration.zero)
                                                    .inMilliseconds
                                                    .toDouble())
                                            .clamp(0.0, totalMs);

                                        return Column(
                                          children: [
                                            SliderTheme(
                                              data: theme.sliderTheme.copyWith(
                                                trackHeight: 4.5,
                                              ),
                                              child: Slider(
                                                value: currentMs,
                                                min: 0,
                                                max: totalMs,
                                                onChanged: (v) {
                                                  setState(
                                                      () => _draggingMs = v);
                                                },
                                                onChangeEnd: (v) async {
                                                  await ctrl.seek(
                                                    Duration(
                                                      milliseconds: v.round(),
                                                    ),
                                                  );
                                                  if (mounted) {
                                                    setState(() =>
                                                        _draggingMs = null);
                                                  }
                                                },
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    Formatters.duration(
                                                      Duration(
                                                        milliseconds:
                                                            currentMs.round(),
                                                      ),
                                                    ),
                                                    style: theme
                                                        .textTheme.labelMedium,
                                                  ),
                                                  Text(
                                                    Formatters.duration(
                                                      ctrl.duration,
                                                    ),
                                                    style: theme
                                                        .textTheme.labelMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),

                                    const SizedBox(height: 12),

                                    // Transporte principal
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          onPressed: ctrl.toggleShuffle,
                                          icon: Icon(
                                            Icons.shuffle_rounded,
                                            color: ctrl.shuffleEnabled
                                                ? accent
                                                : tokens.textSecondary,
                                          ),
                                          tooltip: 'Aleatorio',
                                        ),
                                        IconButton(
                                          onPressed: ctrl.previous,
                                          iconSize: 36,
                                          icon: const Icon(
                                            Icons.skip_previous_rounded,
                                          ),
                                          tooltip: 'Anterior',
                                        ),
                                        SizedBox(
                                          width: 68,
                                          height: 68,
                                          child: FilledButton(
                                            onPressed: ctrl.togglePlayPause,
                                            style: FilledButton.styleFrom(
                                              backgroundColor: accent,
                                              foregroundColor: onAccent,
                                              shape: const CircleBorder(),
                                              padding: EdgeInsets.zero,
                                              elevation: 0,
                                            ),
                                            child: Icon(
                                              ctrl.isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              size: 36,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: ctrl.next,
                                          iconSize: 36,
                                          icon: const Icon(
                                            Icons.skip_next_rounded,
                                          ),
                                          tooltip: 'Siguiente',
                                        ),
                                        IconButton(
                                          onPressed: ctrl.cycleLoopMode,
                                          icon: Icon(
                                            ctrl.loopMode == LoopMode.one
                                                ? Icons.repeat_one_rounded
                                                : Icons.repeat_rounded,
                                            color: ctrl.loopMode != LoopMode.off
                                                ? accent
                                                : tokens.textSecondary,
                                          ),
                                          tooltip: switch (ctrl.loopMode) {
                                            LoopMode.off => 'Sin repetición',
                                            LoopMode.all => 'Repetir todo',
                                            LoopMode.one => 'Repetir canción',
                                          },
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 14),

                                    // Barra inferior de utilidades (Letra, EQ, Velocidad, Timer, Cola)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.surfacePill
                                            .withValues(alpha: 0.88),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _UtilityIconAction(
                                            icon: Icons.lyrics_outlined,
                                            label: 'Letra',
                                            active: false,
                                            onTap: () => showLyricsSheet(
                                              themedCtx,
                                              track: track,
                                              audioController: ctrl,
                                              lyricsService:
                                                  widget.lyricsService,
                                            ),
                                          ),
                                          _UtilityIconAction(
                                            icon: Icons.equalizer_rounded,
                                            label: 'EQ',
                                            active: ctrl.eqEnabled,
                                            onTap: () {
                                              Navigator.of(themedCtx).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      EqualizerScreen(
                                                    audioController: ctrl,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          _UtilityIconAction(
                                            icon: Icons.speed_rounded,
                                            label:
                                                '${ctrl.speed.toStringAsFixed(ctrl.speed == ctrl.speed.truncateToDouble() ? 1 : 2)}x',
                                            active: ctrl.speed != 1.0,
                                            onTap: () =>
                                                _showSpeedSheet(themedCtx),
                                          ),
                                          _UtilityIconAction(
                                            icon: Icons.bedtime_outlined,
                                            label: ctrl.sleepAfterCurrentTrack
                                                ? 'Fin'
                                                : ctrl.sleepRemaining != null
                                                    ? Formatters.duration(
                                                        ctrl.sleepRemaining!,
                                                      )
                                                    : 'Timer',
                                            active: ctrl.hasSleepTimer,
                                            onTap: () =>
                                                _showSleepTimerSheet(themedCtx),
                                          ),
                                          _UtilityIconAction(
                                            icon: Icons.queue_music_rounded,
                                            label: 'Cola',
                                            active: false,
                                            onTap: () =>
                                                _showQueueSheet(themedCtx),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required ThemeData theme,
    required Track track,
    required NowPlayingStyle style,
  }) {
    final styleIcon = switch (style) {
      NowPlayingStyle.classic => Icons.crop_square_rounded,
      NowPlayingStyle.vinyl => Icons.album_rounded,
      NowPlayingStyle.immersive => Icons.view_carousel_rounded,
    };

    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          tooltip: 'Minimizar',
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                'REPRODUCIENDO',
                style: theme.textTheme.labelMedium?.copyWith(
                  letterSpacing: 1.2,
                  fontSize: 10.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                track.album,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _showStylePickerSheet(context, style),
          icon: Icon(styleIcon, size: 22),
          tooltip: 'Estilo de vista (${style.label})',
        ),
        IconButton(
          onPressed: () => showAddToPlaylistSheet(
            context,
            settingsService: widget.settingsService,
            track: track,
          ),
          icon: const Icon(Icons.playlist_add_rounded),
          tooltip: 'Añadir a lista',
        ),
      ],
    );
  }

  Widget _buildArtworkPage({
    required Track item,
    required bool isCurrentPage,
    required NowPlayingStyle style,
    required ThemeData theme,
    required SonoraThemeExtension tokens,
  }) {
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = math.min(constraints.maxWidth, constraints.maxHeight);

        Widget wrapHero(Widget child) {
          if (!isCurrentPage) return child;
          return Hero(
            tag: 'sonora_artwork_${item.id}',
            child: child,
          );
        }

        switch (style) {
          case NowPlayingStyle.classic:
            final size = (maxSide - 24).clamp(170.0, 310.0);
            return Center(
              child: wrapHero(
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.42 : 0.14),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: TrackArtwork(
                    id: item.id,
                    size: size,
                    borderRadius: 26,
                    highRes: true,
                  ),
                ),
              ),
            );

          case NowPlayingStyle.vinyl:
            final discSize = (maxSide - 22).clamp(180.0, 304.0);
            final labelSize = discSize * 0.68;
            return Center(
              child: AnimatedBuilder(
                animation: _vinylController,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: isCurrentPage
                        ? _vinylController.value * 2 * math.pi
                        : 0,
                    child: child,
                  );
                },
                child: Container(
                  width: discSize,
                  height: discSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF19181D),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.32),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.48 : 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Surco sutil del disco
                      Container(
                        width: discSize * 0.86,
                        height: discSize * 0.86,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                            width: 1,
                          ),
                        ),
                      ),
                      wrapHero(
                        TrackArtwork(
                          id: item.id,
                          size: labelSize,
                          borderRadius: labelSize / 2,
                          highRes: true,
                        ),
                      ),
                      // Eje central del vinilo
                      Container(
                        width: discSize * 0.14,
                        height: discSize * 0.14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.scaffoldBackground,
                          border: Border.all(
                            color: theme.colorScheme.primary,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );

          case NowPlayingStyle.immersive:
            final width = (constraints.maxWidth - 4).clamp(200.0, 380.0);
            final height = (constraints.maxHeight - 16).clamp(190.0, 390.0);
            final artSide = math.max(width, height);
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: wrapHero(
                  Container(
                    width: width,
                    height: height,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.45 : 0.18),
                          blurRadius: 26,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: TrackArtwork(
                            id: item.id,
                            size: artSide,
                            borderRadius: 0,
                            highRes: true,
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.55, 1.0],
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.42),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
        }
      },
    );
  }

  Widget _buildControlsContainer({
    required NowPlayingStyle style,
    required SonoraThemeExtension tokens,
    required Widget child,
  }) {
    if (style != NowPlayingStyle.immersive) return child;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: tokens.surfaceCard.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: tokens.borderSubtle.withValues(alpha: 0.7),
          width: 1,
        ),
      ),
      child: child,
    );
  }

  void _showStylePickerSheet(
    BuildContext context,
    NowPlayingStyle currentStyle,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Text(
                  'Estilo del reproductor',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ...NowPlayingStyle.values.map((s) {
                final icon = switch (s) {
                  NowPlayingStyle.classic => Icons.crop_square_rounded,
                  NowPlayingStyle.vinyl => Icons.album_rounded,
                  NowPlayingStyle.immersive => Icons.view_carousel_rounded,
                };
                final selected = s == currentStyle;
                return ListTile(
                  leading: Icon(
                    icon,
                    color: selected ? Theme.of(context).colorScheme.primary : null,
                  ),
                  title: Text(s.label),
                  subtitle: Text(s.description),
                  trailing: selected
                      ? Icon(
                          Icons.check_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    widget.settingsService.setNowPlayingStyle(s);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showSpeedSheet(BuildContext context) {
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    final accent = Theme.of(context).colorScheme.primary;
    final onAccent = Theme.of(context).colorScheme.onPrimary;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Velocidad de reproducción',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: speeds.map((s) {
                  final selected =
                      (widget.audioController.speed - s).abs() < 0.01;
                  return ChoiceChip(
                    label: Text('${s}x'),
                    selected: selected,
                    selectedColor: accent,
                    labelStyle: TextStyle(
                      color: selected ? onAccent : null,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      widget.audioController.setSpeed(s);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSleepTimerSheet(BuildContext context) {
    const presetsMinutes = [10, 15, 30, 45, 60];
    final ctrl = widget.audioController;
    final accent = Theme.of(context).colorScheme.primary;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Temporizador de apagado',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (ctrl.hasSleepTimer)
                      TextButton(
                        onPressed: () {
                          ctrl.cancelSleepTimer();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Desactivar'),
                      ),
                  ],
                ),
              ),
              ...presetsMinutes.map(
                (min) => ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text('$min minutos'),
                  onTap: () {
                    ctrl.setSleepTimer(Duration(minutes: min));
                    Navigator.pop(ctx);
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.last_page_rounded),
                title: const Text('Al finalizar la pista actual'),
                trailing: ctrl.sleepAfterCurrentTrack
                    ? Icon(Icons.check_rounded, color: accent)
                    : null,
                onTap: () {
                  ctrl.setSleepAfterCurrentTrack();
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQueueSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.90,
          builder: (context, scrollController) {
            return ListenableBuilder(
              listenable: widget.audioController,
              builder: (context, _) {
                final queue = widget.audioController.queue;
                final activeIdx = widget.audioController.currentIndex;
                final shuffleOn = widget.audioController.shuffleEnabled;
                final accent = Theme.of(context).colorScheme.primary;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 14, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cola de reproducción (${queue.length})',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  shuffleOn
                                      ? 'Orden aleatorio activo'
                                      : 'Orden original',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: widget.audioController.toggleShuffle,
                            icon: Icon(
                              Icons.shuffle_rounded,
                              color: shuffleOn ? accent : null,
                            ),
                            tooltip: shuffleOn
                                ? 'Restaurar orden original'
                                : 'Mezclar cola',
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: queue.length,
                        itemBuilder: (context, index) {
                          final item = queue[index];
                          final isCurrent = index == activeIdx;
                          return ListTile(
                            leading: TrackArtwork(
                              id: item.id,
                              size: 44,
                              borderRadius: 11,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCurrent ? accent : null,
                                fontWeight: isCurrent
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              item.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: isCurrent
                                ? Icon(
                                    Icons.graphic_eq_rounded,
                                    color: accent,
                                  )
                                : Text(
                                    Formatters.duration(item.duration),
                                    style:
                                        Theme.of(context).textTheme.labelMedium,
                                  ),
                            onTap: () {
                              widget.audioController.jumpToQueueIndex(index);
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _UtilityIconAction extends StatelessWidget {
  const _UtilityIconAction({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = active
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 11,
                color: color,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
