import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Cabecera de marca reutilizable para Sonora.
/// Mantiene un espacio limpio reservado para sustituir el ícono vectorial
/// provisional por el logotipo definitivo en la Fase 2.
class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({
    super.key,
    this.title = 'Sonora',
    this.logoSlot,
    this.trailing = const [],
  });

  final String title;
  final Widget? logoSlot;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = SonoraThemeExtension.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 10, 6),
      child: Row(
        children: [
          logoSlot ??
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tokens.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.graphic_eq_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
          const SizedBox(width: 11),
          Text(
            title,
            style: theme.textTheme.headlineMedium?.copyWith(
              letterSpacing: -0.6,
            ),
          ),
          const Spacer(),
          ...trailing,
        ],
      ),
    );
  }
}
