import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_section_header.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';

/// The business description in its own card; its editor grows out of it.
class BusinessPanelDescriptionCard extends StatelessWidget {
  const BusinessPanelDescriptionCard({
    super.key,
    required this.description,
    required this.onEdit,
  });

  final String description;
  final ValueChanged<ContainerTransformOriginController> onEdit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasDescription = description.isNotEmpty;
    return ContainerTransformTrigger(
      radius: OurnegoRadiusTokens.container,
      color: colorScheme.surface,
      builder: (context, origin) => BusinessPanelPressScale(
        onTap: () => onEdit(origin),
        semanticLabel: 'Editar descripción',
        child: BusinessPanelCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BusinessPanelSectionHeader(
                title: 'Descripción',
                icon: Icons.notes_rounded,
                hintOnly: true,
              ),
              const SizedBox(height: 12),
              Text(
                hasDescription ? description : 'Sin descripcion.',
                style: OurnegoTextStyles.body.copyWith(
                  color: colorScheme.onSurface.withValues(
                    alpha: hasDescription ? 0.85 : 0.55,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
