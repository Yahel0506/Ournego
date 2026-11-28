import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_map_preview.dart';

/// Address and map in one card. Tap anywhere on it to edit the location.
class BusinessPanelLocationCard extends StatelessWidget {
  const BusinessPanelLocationCard({
    super.key,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.onEdit,
  });

  final String address;
  final double latitude;
  final double longitude;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return BusinessPanelPressScale(
      onTap: onEdit,
      semanticLabel: 'Editar ubicación, $address',
      child: BusinessPanelCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 22,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ubicación',
                        style: OurnegoTextStyles.caption.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: OurnegoTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const BusinessPanelEditHint(),
              ],
            ),
            const SizedBox(height: 14),
            BusinessPanelMapPreview(
              latitude: latitude,
              longitude: longitude,
              radius: 20,
            ),
          ],
        ),
      ),
    );
  }
}
