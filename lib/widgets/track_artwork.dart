import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/theme/app_theme.dart';

class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.id,
    this.type = ArtworkType.AUDIO,
    this.size = 48,
    this.borderRadius = 12,
    this.highRes = false,
  });

  final int id;
  final ArtworkType type;
  final double size;
  final double borderRadius;
  final bool highRes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark
        ? SonoraColors.darkSurfaceVariant
        : SonoraColors.lightSurfaceVariant;
    final iconColor = SonoraColors.accent.withValues(alpha: isDark ? 0.85 : 0.78);

    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.music_note_rounded,
        size: size * 0.44,
        color: iconColor,
      ),
    );

    if (id <= 0) return fallback;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          width: size,
          height: size,
          child: QueryArtworkWidget(
            id: id,
            type: type,
            artworkWidth: size,
            artworkHeight: size,
            artworkFit: BoxFit.cover,
            artworkBorder: BorderRadius.circular(borderRadius),
            artworkQuality: FilterQuality.low,
            size: highRes ? 480 : 160,
            quality: highRes ? 75 : 50,
            keepOldArtwork: true,
            nullArtworkWidget: fallback,
          ),
        ),
      ),
    );
  }
}
