import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../services/audio_controller.dart';
import '../services/settings_service.dart';
import '../widgets/playlist_sheets.dart';
import '../widgets/track_artwork.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({
    super.key,
    required this.audioController,
    required this.settingsService,
  });

  final AudioController audioController;
  final SettingsService settingsService;

  static Future<void> open(
    BuildContext context, {
    required AudioController audioController,
    required SettingsService settingsService,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) => NowPlayingScreen(
          audioController: audioController,
          settingsService: settingsService,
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

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double? _draggingMs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfacePill = isDark
        ? SonoraColors.darkSurfaceVariant
        : SonoraColors.lightSurfaceVariant;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.audioController,
        widget.settingsService,
      ]),
      builder: (context, _) {
        final track = widget.audioController.currentTrack;
        if (track == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('No hay ninguna canción activa')),
          );
        }

        final isFav = widget.settingsService.isFavorite(track.id);
        final ctrl = widget.audioController;

        return GestureDetector(
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) > 420) {
              Navigator.of(context).maybePop();
            }
          },
          child: Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  children: [
                    const SizedBox(height: 6),
                    // Barra superior limpia
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 30,
                          ),
                          tooltip: 'Minimizar',
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                'REPRODUCIENDO',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  letterSpacing: 1.2,
                                  fontSize: 11,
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
                          onPressed: () => showAddToPlaylistSheet(
                            context,
                            settingsService: widget.settingsService,
                            track: track,
                          ),
                          icon: const Icon(Icons.playlist_add_rounded),
                          tooltip: 'Añadir a lista',
                        ),
                      ],
                    ),

                    // Carátula protagonista con Hero
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final artSize = constraints.maxWidth
                                .clamp(200.0, 320.0)
                                .clamp(180.0, constraints.maxHeight - 16);
                            return Hero(
                              tag: 'sonora_artwork_${track.id}',
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.45 : 0.12,
                                      ),
                                      blurRadius: 28,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: TrackArtwork(
                                  id: track.id,
                                  size: artSize,
                                  borderRadius: 28,
                                  highRes: true,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // Zona ergonómica inferior (uso con una mano)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontSize: 22,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () =>
                              widget.settingsService.toggleFavorite(track.id),
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav
                                ? SonoraColors.accent
                                : theme.colorScheme.onSurfaceVariant,
                            size: 26,
                          ),
                          tooltip: isFav
                              ? 'Quitar de Favoritas'
                              : 'Marcar como favorita',
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Barra de progreso interactiva
                    StreamBuilder<Duration>(
                      stream: ctrl.positionStream,
                      initialData: ctrl.position,
                      builder: (context, snapshot) {
                        final totalMs = ctrl.duration.inMilliseconds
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
                                  setState(() => _draggingMs = v);
                                },
                                onChangeEnd: (v) async {
                                  await ctrl.seek(
                                    Duration(milliseconds: v.round()),
                                  );
                                  if (mounted) {
                                    setState(() => _draggingMs = null);
                                  }
                                },
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    Formatters.duration(
                                      Duration(milliseconds: currentMs.round()),
                                    ),
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  Text(
                                    Formatters.duration(ctrl.duration),
                                    style: theme.textTheme.labelMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // Controles principales de transporte
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: ctrl.toggleShuffle,
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: ctrl.shuffleEnabled
                                ? SonoraColors.accent
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          tooltip: 'Aleatorio',
                        ),
                        IconButton(
                          onPressed: ctrl.previous,
                          iconSize: 36,
                          icon: const Icon(Icons.skip_previous_rounded),
                          tooltip: 'Anterior',
                        ),
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: FilledButton(
                            onPressed: ctrl.togglePlayPause,
                            style: FilledButton.styleFrom(
                              backgroundColor: SonoraColors.accent,
                              foregroundColor: Colors.white,
                              shape: const CircleBorder(),
                              padding: EdgeInsets.zero,
                              elevation: 0,
                            ),
                            child: Icon(
                              ctrl.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 38,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: ctrl.next,
                          iconSize: 36,
                          icon: const Icon(Icons.skip_next_rounded),
                          tooltip: 'Siguiente',
                        ),
                        IconButton(
                          onPressed: ctrl.cycleLoopMode,
                          icon: Icon(
                            ctrl.loopMode == LoopMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: ctrl.loopMode != LoopMode.off
                                ? SonoraColors.accent
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          tooltip: switch (ctrl.loopMode) {
                            LoopMode.off => 'Sin repetición',
                            LoopMode.all => 'Repetir todo',
                            LoopMode.one => 'Repetir canción',
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Barra inferior de utilidades (Velocidad, Temporizador, Cola)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: surfacePill,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _UtilityPillButton(
                            icon: Icons.speed_rounded,
                            label:
                                '${ctrl.speed.toStringAsFixed(ctrl.speed == ctrl.speed.truncateToDouble() ? 1 : 2)}x',
                            active: ctrl.speed != 1.0,
                            onTap: () => _showSpeedSheet(context),
                          ),
                          _UtilityPillButton(
                            icon: Icons.bedtime_outlined,
                            label: ctrl.sleepAfterCurrentTrack
                                ? 'Fin pista'
                                : ctrl.sleepRemaining != null
                                    ? Formatters.duration(ctrl.sleepRemaining!)
                                    : 'Temporizador',
                            active: ctrl.hasSleepTimer,
                            onTap: () => _showSleepTimerSheet(context),
                          ),
                          _UtilityPillButton(
                            icon: Icons.queue_music_rounded,
                            label: 'Cola (${ctrl.queue.length})',
                            active: false,
                            onTap: () => _showQueueSheet(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSpeedSheet(BuildContext context) {
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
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
                  final selected = (widget.audioController.speed - s).abs() < 0.01;
                  return ChoiceChip(
                    label: Text('${s}x'),
                    selected: selected,
                    selectedColor: SonoraColors.accent,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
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
                    ? const Icon(Icons.check_rounded, color: SonoraColors.accent)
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
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.88,
          builder: (context, scrollController) {
            return ListenableBuilder(
              listenable: widget.audioController,
              builder: (context, _) {
                final queue = widget.audioController.queue;
                final activeIdx = widget.audioController.currentIndex;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: Text(
                        'Cola de reproducción (${queue.length})',
                        style: Theme.of(context).textTheme.titleLarge,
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
                                color: isCurrent ? SonoraColors.accent : null,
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
                                ? const Icon(
                                    Icons.graphic_eq_rounded,
                                    color: SonoraColors.accent,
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

class _UtilityPillButton extends StatelessWidget {
  const _UtilityPillButton({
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
    final color = active
        ? SonoraColors.accent
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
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
