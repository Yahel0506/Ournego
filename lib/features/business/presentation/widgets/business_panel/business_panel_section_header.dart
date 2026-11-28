import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';

/// Section heading with its icon, and optionally an action on the right.
class BusinessPanelSectionHeader extends StatelessWidget {
  const BusinessPanelSectionHeader({
    super.key,
    required this.title,
    required this.icon,
    this.onEdit,
    this.actionIcon = Icons.edit_rounded,
    this.hintOnly = false,
  });

  final String title;
  final IconData icon;

  /// Null hides the action (a heading without a single thing to edit).
  final VoidCallback? onEdit;
  final IconData actionIcon;

  /// Shows a plain pencil instead of a button: the tile that holds this
  /// header is what gets tapped.
  final bool hintOnly;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 22, color: colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: OurnegoTextStyles.sheetTitle.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
        ),
        if (hintOnly)
          const BusinessPanelEditHint()
        else if (onEdit != null)
          OurnegoIconButton(
            size: OurnegoIconButtonSize.s28,
            icon: actionIcon,
            semanticLabel: actionIcon == Icons.add_rounded
                ? 'Agregar en $title'
                : 'Editar $title',
            onPressed: onEdit!,
          ),
      ],
    );
  }
}
