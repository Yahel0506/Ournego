import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/presentation/widgets/business_report_dialog_widget.dart';
import 'package:ournego/shared/widgets/ournego_content_container.dart';

/// Owner's panel notice for open reports that do not hide the listing (closed,
/// incorrect information, duplicate, other). Counts by reason only: who
/// reported and what they wrote stay private.
class BusinessOpenReportsNotice extends StatelessWidget {
  const BusinessOpenReportsNotice({super.key, required this.summary});

  final Map<BusinessReportReason, int> summary;

  @override
  Widget build(BuildContext context) {
    final entries = summary.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    return OurnegoContentContainer(
      child: Padding(
        padding: const EdgeInsets.all(OurnegoSpacingTokens.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.flag_outlined,
                  color: OurnegoColorTokens.warning,
                  size: 20,
                ),
                SizedBox(width: OurnegoSpacingTokens.xs),
                Expanded(
                  child: Text(
                    'Reportes por revisar',
                    key: Key('openReportsTitle'),
                    style: OurnegoTextStyles.body,
                  ),
                ),
              ],
            ),
            const SizedBox(height: OurnegoSpacingTokens.xs),
            Text(
              entries.map((e) => '${e.key.label} (${e.value})').join(' · '),
              key: const Key('openReportsSummary'),
              style: OurnegoTextStyles.bodyCompact,
            ),
            const SizedBox(height: OurnegoSpacingTokens.xs),
            const Text(
              'Revisa los datos de tu negocio. El equipo también los revisará.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
