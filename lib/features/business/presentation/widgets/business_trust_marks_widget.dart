import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';
import 'package:ournego/shared/widgets/ournego_alert_dialog.dart';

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

/// The community verification mark. Tapping it explains what it means and what
/// it does not.
class BusinessVerifiedMark extends StatelessWidget {
  const BusinessVerifiedMark({super.key, this.size = 20});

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
          padding: const EdgeInsets.all(4),
          child: Icon(
            Icons.verified_rounded,
            key: const Key('businessVerifiedMark'),
            size: size,
            color: OurnegoColorTokens.info,
          ),
        ),
      ),
    );
  }
}

Future<void> showBusinessVerifiedHelp(BuildContext context) {
  return showOurnegoDialog<void>(
    context: context,
    builder: (dialogContext) => OurnegoAlertDialog(
      title: 'Negocio confirmado',
      content:
          'Varias personas de la comunidad confirmaron que este negocio '
          'existe. La palomita es del negocio: no acredita que quien lo '
          'registró sea su propietario.',
      primaryAction: OurnegoDialogAction(
        label: 'Entendido',
        onPressed: () => Navigator.of(dialogContext).pop(),
      ),
    ),
  );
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
