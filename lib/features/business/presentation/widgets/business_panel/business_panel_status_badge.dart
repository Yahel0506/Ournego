import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';

/// Pill with the publication state of the listing.
class BusinessPanelStatusBadge extends StatelessWidget {
  const BusinessPanelStatusBadge({super.key, required this.status});

  final BusinessReviewStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    final Color background;
    final Color border;
    final Color circle;
    final Color mark;
    final Color text;
    final IconData icon;
    final String label;

    if (status == BusinessReviewStatus.approved) {
      label = 'Publicado';
      icon = Icons.check_rounded;
      if (isDark) {
        background = OurnegoColorTokens.verdeCastleton;
        border = OurnegoColorTokens.aguamarina.withValues(alpha: 0.25);
        circle = OurnegoColorTokens.aguamarina;
        mark = OurnegoColorTokens.noche;
        text = colorScheme.onSurface;
      } else {
        background = OurnegoColorTokens.verdeMenta;
        border = OurnegoColorTokens.verdeCastleton.withValues(alpha: 0.18);
        circle = OurnegoColorTokens.verdeCastleton;
        mark = Colors.white;
        text = colorScheme.onSurface;
      }
    } else {
      final (accent, statusIcon, statusLabel) = switch (status) {
        BusinessReviewStatus.rejected => (
          OurnegoColorTokens.error,
          Icons.close_rounded,
          'No aprobado',
        ),
        BusinessReviewStatus.withdrawn => (
          OurnegoColorTokens.warning,
          Icons.remove_rounded,
          'Retirado',
        ),
        _ => (
          OurnegoColorTokens.warning,
          Icons.hourglass_top_rounded,
          'En revisión',
        ),
      };
      label = statusLabel;
      icon = statusIcon;
      background = Color.alphaBlend(
        accent.withValues(alpha: 0.16),
        colorScheme.surface,
      );
      border = accent.withValues(alpha: 0.3);
      circle = accent;
      mark = Colors.white;
      text = colorScheme.onSurface;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Container(
          height: 30,
          padding: const EdgeInsets.only(left: 5, right: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(OurnegoRadiusTokens.full),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: circle,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 15, color: mark),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: OurnegoTextStyles.bodyCompact.copyWith(
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
