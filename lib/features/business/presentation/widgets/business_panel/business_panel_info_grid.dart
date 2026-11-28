import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';

/// Phone and hours, each in its own card. Tapping a card edits it.
class BusinessPanelInfoGrid extends StatelessWidget {
  const BusinessPanelInfoGrid({
    super.key,
    required this.ownedBusiness,
    required this.onEditPhone,
    required this.onEditHours,
  });

  final OwnedBusinessProfile ownedBusiness;
  final ValueChanged<ContainerTransformOriginController> onEditPhone;
  final ValueChanged<ContainerTransformOriginController> onEditHours;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessPanelInfoRow(
          icon: Icons.phone_outlined,
          title: 'Telefono',
          value: ownedBusiness.phoneNumber ?? 'No configurado',
          onEdit: onEditPhone,
        ),
        const SizedBox(height: _gap),
        BusinessPanelInfoRow(
          icon: Icons.schedule_rounded,
          title: 'Horarios',
          onEdit: onEditHours,
        ),
      ],
    );
  }
}

/// One editable fact as a card: tap anywhere on it to edit; the editor grows
/// out of the card. Without a [value] the title alone is shown.
class BusinessPanelInfoRow extends StatelessWidget {
  const BusinessPanelInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onEdit,
    this.value,
    this.maxLines = 2,
  });

  final IconData icon;
  final String title;
  final String? value;
  final ValueChanged<ContainerTransformOriginController> onEdit;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final value = this.value;
    return ContainerTransformTrigger(
      radius: OurnegoRadiusTokens.container,
      color: colorScheme.surface,
      builder: (context, origin) => BusinessPanelPressScale(
        onTap: () => onEdit(origin),
        semanticLabel: value == null
            ? 'Editar $title'
            : 'Editar $title, $value',
        child: BusinessPanelCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: value == null
                    ? Text(
                        title,
                        style: OurnegoTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: OurnegoTextStyles.caption.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            value,
                            maxLines: maxLines,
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
        ),
      ),
    );
  }
}
