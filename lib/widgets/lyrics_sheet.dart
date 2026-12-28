import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';
import '../models/lyrics_data.dart';
import '../models/track.dart';
import '../services/audio_controller.dart';
import '../services/lyrics_service.dart';
import '../theme/app_theme.dart';

Future<void> showLyricsSheet(
  BuildContext context, {
  required Track track,
  required AudioController audioController,
  required LyricsService lyricsService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LyricsSheetContent(
      track: track,
      audioController: audioController,
      lyricsService: lyricsService,
    ),
  );
}

class _LyricsSheetContent extends StatefulWidget {
  const _LyricsSheetContent({
    required this.track,
    required this.audioController,
    required this.lyricsService,
  });

  final Track track;
  final AudioController audioController;
  final LyricsService lyricsService;

  @override
  State<_LyricsSheetContent> createState() => _LyricsSheetContentState();
}

class _LyricsSheetContentState extends State<_LyricsSheetContent> {
  final ScrollController _scrollController = ScrollController();

  LyricsData? _lyrics;
  bool _loading = true;
  int _lastAutoScrolledLine = -1;
  bool _userScrolling = false;
  int _loadedTrackId = -1;

  @override
  void initState() {
    super.initState();
    widget.audioController.addListener(_onAudioChanged);
    _loadForTrack(widget.audioController.currentTrack ?? widget.track);
  }

  void _onAudioChanged() {
    final active = widget.audioController.currentTrack;
    if (active != null && active.id != _loadedTrackId) {
      _loadForTrack(active);
    }
  }

  Future<void> _loadForTrack(Track track) async {
    _loadedTrackId = track.id;
    _lastAutoScrolledLine = -1;
    if (mounted) {
      setState(() {
        _loading = true;
        _lyrics = null;
      });
    }
    final loaded = await widget.lyricsService.loadLyrics(track);
    if (!mounted || _loadedTrackId != track.id) return;
    setState(() {
      _lyrics = loaded;
      _loading = false;
    });
  }

  void _scrollToLine(int index) {
    if (_userScrolling || !_scrollController.hasClients) return;
    if (index < 0 || index == _lastAutoScrolledLine) return;
    _lastAutoScrolledLine = index;
    const estimatedExtent = 52.0;
    final target = (index * estimatedExtent - 130)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    widget.audioController.removeListener(_onAudioChanged);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = SonoraThemeExtension.of(context);
    final activeTrack = widget.audioController.currentTrack ?? widget.track;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.70,
      minChildSize: 0.42,
      maxChildSize: 0.92,
      builder: (context, sheetScroll) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Letra',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activeTrack.title} · ${activeTrack.artist}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  if (_lyrics != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfacePill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _lyrics!.isSynced
                            ? '${_lyrics!.sourceLabel} · Sync'
                            : _lyrics!.sourceLabel,
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.primary,
                      ),
                    )
                  : _lyrics == null || _lyrics!.isEmpty
                      ? _buildEmptyState(theme, tokens)
                      : _buildLyricsBody(theme, tokens, _lyrics!),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(ThemeData theme, SonoraThemeExtension tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: tokens.surfacePill,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.lyrics_outlined,
                size: 30,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Sin letra disponible',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'No se encontró un archivo .lrc en la misma carpeta ni letras incrustadas en este audio.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLyricsBody(
    ThemeData theme,
    SonoraThemeExtension tokens,
    LyricsData lyrics,
  ) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null) {
          _userScrolling = true;
        } else if (notification is ScrollEndNotification) {
          Future<void>.delayed(const Duration(seconds: 3), () {
            if (mounted) _userScrolling = false;
          });
        }
        return false;
      },
      child: StreamBuilder<Duration>(
        stream: widget.audioController.positionStream,
        initialData: widget.audioController.position,
        builder: (context, snapshot) {
          final pos = snapshot.data ?? Duration.zero;
          final activeIdx = lyrics.activeLineIndex(pos);

          if (lyrics.isSynced && activeIdx >= 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _scrollToLine(activeIdx);
            });
          }

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 42),
            itemCount: lyrics.lines.length,
            itemBuilder: (context, index) {
              final line = lyrics.lines[index];
              final isActive = lyrics.isSynced && index == activeIdx;
              final isPast = lyrics.isSynced && activeIdx >= 0 && index < activeIdx;

              if (line.text.isEmpty) {
                return const SizedBox(height: 14);
              }

              return InkWell(
                onTap: line.timestamp != null
                    ? () => widget.audioController.seek(line.timestamp!)
                    : null,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 9,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (lyrics.isSynced && line.timestamp != null) ...[
                        SizedBox(
                          width: 42,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              Formatters.duration(line.timestamp!),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11,
                                color: isActive
                                    ? theme.colorScheme.primary
                                    : tokens.textSecondary.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: (theme.textTheme.bodyLarge ?? const TextStyle())
                              .copyWith(
                            fontSize: isActive ? 18.5 : 16,
                            height: 1.45,
                            fontWeight:
                                isActive ? FontWeight.w700 : FontWeight.w500,
                            color: isActive
                                ? theme.colorScheme.primary
                                : isPast
                                    ? tokens.textSecondary
                                        .withValues(alpha: 0.65)
                                    : tokens.textPrimary
                                        .withValues(alpha: lyrics.isSynced ? 0.85 : 0.95),
                          ),
                          child: Text(line.text),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
