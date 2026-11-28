import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_labels.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_name_row.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';

/// Top of the edit screen: the name, big and centered, and the category as a
/// badge that opens its options.
class BusinessPanelIdentityHeader extends StatelessWidget {
  const BusinessPanelIdentityHeader({
    super.key,
    required this.ownedBusiness,
    required this.onEditName,
    required this.onEditCategory,
  });

  final OwnedBusinessProfile ownedBusiness;
  final ValueChanged<ContainerTransformOriginController> onEditName;
  final ValueChanged<ContainerTransformOriginController> onEditCategory;

  static const double _hintSlot = 32;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        // The name editor grows out of the name.
        ContainerTransformTrigger(
          radius: OurnegoRadiusTokens.md,
          color: Theme.of(context).scaffoldBackgroundColor,
          builder: (context, origin) => BusinessPanelPressScale(
            onTap: () => onEditName(origin),
            semanticLabel: 'Editar nombre, ${ownedBusiness.name}',
            // Like the title of the panel: the name takes the width, scrolls
            // when it does not fit and the pencil stays at its side. The empty
            // box on the left keeps the name centered.
            child: Row(
              children: [
                const SizedBox(width: _hintSlot),
                Expanded(
                  child: BusinessPanelNameMarquee(
                    name: ownedBusiness.name,
                    alignment: Alignment.center,
                    style: OurnegoTextStyles.display.copyWith(
                      fontSize: 36,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(
                  width: _hintSlot,
                  child: Center(child: BusinessPanelEditHint(size: 22)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // The options grow out of the badge.
        ContainerTransformTrigger(
          radius: OurnegoRadiusTokens.full,
          color: colorScheme.surface,
          builder: (context, origin) => BusinessPanelPressScale(
            onTap: () => onEditCategory(origin),
            semanticLabel:
                'Categoría, ${businessTypeLabel(ownedBusiness.category)}. '
                'Cambiar',
            child: Container(
              height: 40,
              padding: const EdgeInsets.only(left: 14, right: 10),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(OurnegoRadiusTokens.full),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    businessCategoryIcon(ownedBusiness.category),
                    size: 20,
                    color: colorScheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    businessTypeLabel(ownedBusiness.category),
                    style: OurnegoTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: colorScheme.onSurface,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
