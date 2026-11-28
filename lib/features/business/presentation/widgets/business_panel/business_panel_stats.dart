import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_icons.dart';

/// Interactions, favorites (one row) and reviews (full width).
class BusinessPanelStats extends ConsumerWidget {
  const BusinessPanelStats({super.key, required this.businessId});

  final String businessId;

  static const Color _amber = Color(0xFFFFC107);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(businessPanelMetricsProvider(businessId));
    final metrics = metricsAsync.value;
    final loading = metricsAsync.isLoading;
    String format(String value) => loading ? '--' : value;

    final interactions = format('${metrics?.monthlyInteractions ?? 0}');
    final favorites = format('${metrics?.favoriteCount ?? 0}');
    final rating = format((metrics?.averageRating ?? 0).toStringAsFixed(1));

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                accent: OurnegoColorTokens.mentaOscuro,
                iconBuilder: (c) => BusinessPanelIcon(
                  shape: BusinessPanelIconShape.hand,
                  color: c,
                ),
                value: interactions,
                label: 'Interacciones',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                accent: OurnegoColorTokens.azulCielo,
                iconBuilder: (c) =>
                    Icon(Icons.favorite_rounded, size: 28, color: c),
                value: favorites,
                label: 'Favoritos',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _StatCard(
          accent: _amber,
          iconBuilder: (c) => Icon(Icons.star_rounded, size: 28, color: c),
          value: rating,
          label: 'Opiniones',
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.accent,
    required this.iconBuilder,
    required this.value,
    required this.label,
  });

  final Color accent;
  final Widget Function(Color color) iconBuilder;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$label, $value',
      excludeSemantics: true,
      child: BusinessPanelCard(
        height: 74,
        child: Row(
          children: [
            const SizedBox(width: 15),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  accent.withValues(alpha: 0.18),
                  colorScheme.surface,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: iconBuilder(accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OurnegoTextStyles.headline.copyWith(
                      fontSize: 22,
                      color: colorScheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OurnegoTextStyles.caption.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
