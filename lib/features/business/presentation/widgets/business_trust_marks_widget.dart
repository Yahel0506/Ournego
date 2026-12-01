import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';
import 'package:ournego/shared/widgets/ournego_dialog_surface.dart';

/// How long a listing keeps the "Nuevo" label when nobody has verified it.
const Duration businessNewLabelDuration = Duration(days: 14);

/// Whether the "Nuevo" label applies: the listing was published less than 14
/// days ago and does not carry the verified mark yet. Whichever happens first
/// removes it.
bool businessIsNew({
  required DateTime? publishedAt,
  required DateTime? verifiedAt,
  DateTime? now,
}) {
  if (publishedAt == null || verifiedAt != null) return false;
  return (now ?? DateTime.now()).difference(publishedAt) <
      businessNewLabelDuration;
}

/// Blue of the verified seal: bright enough to read on glass and photos in
/// both themes.
const Color businessVerifiedColor = Color(0xFF1B8CF0);

/// The seal itself, without tap behaviour. Used by the mark and the help.
class BusinessVerifiedBadge extends StatelessWidget {
  const BusinessVerifiedBadge({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.verified_rounded,
      key: const Key('businessVerifiedMark'),
      size: size,
      color: businessVerifiedColor,
    );
  }
}

/// The community verification mark, shown to the left of the name. Tapping it
/// explains what it means.
class BusinessVerifiedMark extends StatelessWidget {
  const BusinessVerifiedMark({super.key, this.size = 24});

  final double size;

  static const String semanticLabel = 'Negocio confirmado por la comunidad';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      excludeSemantics: true,
      onTap: () => showBusinessVerifiedHelp(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showBusinessVerifiedHelp(context),
        child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: BusinessVerifiedBadge(size: size),
        ),
      ),
    );
  }
}

/// Short explanation: the badge to the left of "Negocio verificado", one
/// sentence and an "Entendido" button.
Future<void> showBusinessVerifiedHelp(BuildContext context) {
  return showOurnegoDialog<void>(
    context: context,
    builder: (dialogContext) => const _VerifiedHelpDialog(),
  );
}

class _VerifiedHelpDialog extends StatelessWidget {
  const _VerifiedHelpDialog();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Material(
          type: MaterialType.transparency,
          child: OurnegoDialogSurface(
            customHorizontalPadding: OurnegoSpacingTokens.sm,
            customVerticalPadding: OurnegoSpacingTokens.md,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OurnegoSpacingTokens.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BusinessVerifiedBadge(size: 28),
                      const SizedBox(width: OurnegoSpacingTokens.xs),
                      Expanded(
                        child: Text(
                          'Negocio verificado',
                          key: const Key('verifiedHelpTitle'),
                          style: OurnegoTextStyles.title,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OurnegoSpacingTokens.sm),
                  Text(
                    'La existencia de este negocio ha sido confirmada por '
                    'varias personas de la comunidad.',
                    key: const Key('verifiedHelpText'),
                    style: OurnegoTextStyles.bodyCompact,
                  ),
                  const SizedBox(height: OurnegoSpacingTokens.md),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OurnegoButton.primary(
                      key: const Key('verifiedHelpButton'),
                      size: OurnegoButtonSize.compact,
                      label: 'Entendido',
                      onPressed: () => Navigator.of(context).pop(),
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

/// Neutral "Nuevo" label for recently published, not yet verified listings.
class BusinessNewLabel extends StatelessWidget {
  const BusinessNewLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('businessNewLabel'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Nuevo',
        style: OurnegoTextStyles.bodyCompact.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colorScheme.primary,
        ),
      ),
    );
  }
}
