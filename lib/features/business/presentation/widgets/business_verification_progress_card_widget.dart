import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/shared/widgets/ournego_content_container.dart';

/// Text of the owner's progress line, for example
/// "3 de 5 confirmaciones · faltan 4 días".
String businessVerificationProgressText(BusinessVerificationProgress p) {
  final base = '${p.confirmations} de ${p.required} confirmaciones';
  if (p.daysRemaining <= 0) return base;
  final days = p.daysRemaining == 1
      ? 'falta 1 día'
      : 'faltan ${p.daysRemaining} días';
  return '$base · $days';
}

/// Owner's panel card: aggregate progress towards the community mark, without
/// identities. Hidden once the listing is verified or while loading/failing.
class BusinessVerificationProgressCard extends ConsumerWidget {
  const BusinessVerificationProgressCard({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref
        .watch(businessVerificationProgressProvider(businessId))
        .value;
    if (progress == null || progress.verified) return const SizedBox.shrink();
    final fraction = progress.required == 0
        ? 0.0
        : (progress.confirmations / progress.required).clamp(0.0, 1.0);
    return OurnegoContentContainer(
      child: Padding(
        padding: const EdgeInsets.all(OurnegoSpacingTokens.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirmación de la comunidad', style: OurnegoTextStyles.body),
            const SizedBox(height: OurnegoSpacingTokens.xs),
            LinearProgressIndicator(
              key: const Key('verificationProgressBar'),
              value: fraction,
              minHeight: 6,
              borderRadius: BorderRadius.circular(999),
            ),
            const SizedBox(height: OurnegoSpacingTokens.xs),
            Text(
              businessVerificationProgressText(progress),
              key: const Key('verificationProgressText'),
              style: OurnegoTextStyles.bodyCompact,
            ),
          ],
        ),
      ),
    );
  }
}
