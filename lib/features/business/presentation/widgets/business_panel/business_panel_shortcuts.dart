import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_icons.dart';

/// "Catálogo" and "Mi centro": two identical, still unavailable shortcuts.
class BusinessPanelShortcuts extends StatelessWidget {
  const BusinessPanelShortcuts({
    super.key,
    required this.onCatalogTap,
    required this.onCenterTap,
  });

  final VoidCallback onCatalogTap;
  final VoidCallback onCenterTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ShortcutCard(
            title: 'Catálogo',
            onTap: onCatalogTap,
            iconBuilder: (c) => BusinessPanelIcon(
              shape: BusinessPanelIconShape.store,
              color: c,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ShortcutCard(
            title: 'Mi centro',
            onTap: onCenterTap,
            iconBuilder: (c) => Icon(Icons.lock_rounded, size: 28, color: c),
          ),
        ),
      ],
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.title,
    required this.onTap,
    required this.iconBuilder,
  });

  final String title;
  final VoidCallback onTap;
  final Widget Function(Color color) iconBuilder;

  // Mint icon box, from the design (no token exists for these blends).
  static const Color _boxLight = Color(0xFFC5F6E3);
  static const Color _boxDark = Color(0xFF275141);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final iconColor = isDark
        ? OurnegoColorTokens.aguamarina
        : OurnegoColorTokens.verdeCastleton;

    return BusinessPanelPressScale(
      onTap: onTap,
      semanticLabel: '$title, próximamente',
      child: BusinessPanelCard(
        height: 132,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? _boxDark : _boxLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: iconBuilder(iconColor),
              ),
              const Spacer(),
              Text(
                title,
                style: OurnegoTextStyles.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Próximamente',
                style: OurnegoTextStyles.caption.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
