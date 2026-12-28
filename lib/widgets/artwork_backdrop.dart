import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Fondo difuminado ligero con velo de contraste basado en la carátula en caché.
/// Usa downsampling (64x64) + RepaintBoundary para evitar recalcular blur en
/// cada frame y cuidar la GPU en dispositivos de gama baja y media.
class ArtworkBackdrop extends StatelessWidget {
  const ArtworkBackdrop({
    super.key,
    required this.artworkFile,
    required this.enabled,
    this.compact = false,
  });

  final File? artworkFile;
  final bool enabled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = SonoraThemeExtension.of(context);
    final file = enabled ? artworkFile : null;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: file == null
          ? const SizedBox.shrink(key: ValueKey('no_art_backdrop'))
          : RepaintBoundary(
              key: ValueKey(file.path),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX: compact ? 16 : 24,
                      sigmaY: compact ? 16 : 24,
                      tileMode: TileMode.clamp,
                    ),
                    child: Image(
                      image: ResizeImage(
                        FileImage(file),
                        width: 64,
                        height: 64,
                      ),
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.low,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: compact
                          ? LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                tokens.miniPlayerScrim,
                                tokens.miniPlayerScrim.withValues(alpha: 0.90),
                              ],
                            )
                          : LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.55, 1.0],
                              colors: [
                                tokens.playerScrimStart,
                                Color.lerp(
                                  tokens.playerScrimStart,
                                  tokens.playerScrimEnd,
                                  0.55,
                                )!,
                                tokens.playerScrimEnd,
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
