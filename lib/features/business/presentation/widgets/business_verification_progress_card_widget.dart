import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/shared/widgets/ournego_content_container.dart';

/// Text under the confirmations bar, for example "3 de 5 confirmaciones".
String businessConfirmationsText(BusinessVerificationProgress p) =>
    '${p.confirmations} de ${p.required} confirmaciones';

/// Text under the days bar, for example "2 de 7 días" (days already passed).
String businessDaysText(BusinessVerificationProgress p) =>
    '${businessDaysElapsed(p)} de ${p.windowDays} días';

/// Days of the time criterion that already passed.
int businessDaysElapsed(BusinessVerificationProgress p) =>
    (p.windowDays - p.daysRemaining).clamp(0, p.windowDays);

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
    final showDays = progress.windowDays > 0 && progress.daysRemaining > 0;
    return OurnegoContentContainer(
      child: Padding(
        padding: const EdgeInsets.all(OurnegoSpacingTokens.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirmación de la comunidad', style: OurnegoTextStyles.body),
            const SizedBox(height: OurnegoSpacingTokens.xs),
            _ProgressRow(
              barKey: const Key('verificationProgressBar'),
              textKey: const Key('verificationProgressText'),
              fraction: progress.required == 0
                  ? 0.0
                  : progress.confirmations / progress.required,
              text: businessConfirmationsText(progress),
            ),
            if (showDays) ...[
              const SizedBox(height: OurnegoSpacingTokens.xs),
              _ProgressRow(
                barKey: const Key('verificationDaysBar'),
                textKey: const Key('verificationDaysText'),
                fraction: businessDaysElapsed(progress) / progress.windowDays,
                text: businessDaysText(progress),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.barKey,
    required this.textKey,
    required this.fraction,
    required this.text,
  });

  final Key barKey;
  final Key textKey;
  final double fraction;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          key: barKey,
          value: fraction.clamp(0.0, 1.0),
          minHeight: 6,
          borderRadius: BorderRadius.circular(999),
        ),
        const SizedBox(height: 4),
        Text(text, key: textKey, style: OurnegoTextStyles.bodyCompact),
      ],
    );
  }
}
