import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_labels.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_anchored_position.dart';
import 'package:ournego/shared/widgets/ournego_popover_surface.dart';

/// Dropdown with every category; pops with the chosen one.
class BusinessPanelCategoryPopover extends StatelessWidget {
  const BusinessPanelCategoryPopover({super.key, required this.selected});

  final int selected;

  static const int _count = 13;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ContainerTransformAnchoredPosition(
      centered: true,
      child: Material(
        key: const ValueKey('categoryPopover'),
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280, maxHeight: 380),
          child: OurnegoPopoverSurface(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var category = 0; category < _count; category++)
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(context).pop(category),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              businessCategoryIcon(category),
                              size: 20,
                              color: colorScheme.onSurface,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                businessTypeLabel(category),
                                style: OurnegoTextStyles.body.copyWith(
                                  fontWeight: category == selected
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (category == selected)
                              Icon(
                                Icons.check_rounded,
                                size: 20,
                                color: colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
