import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/business/presentation/widgets/business_report_dialog_widget.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_content_container.dart';

/// A listing with reports waiting for a decision: reasons, notes and how many
/// distinct people reported it. Appealed cases carry a visible mark.
class ReportCaseCard extends StatelessWidget {
  const ReportCaseCard({
    super.key,
    required this.reportCase,
    required this.enabled,
    required this.onDismiss,
    required this.onUphold,
    required this.onHistory,
    required this.onFlag,
  });

  final ReportCase reportCase;
  final bool enabled;
  final VoidCallback onDismiss;
  final VoidCallback onUphold;
  final VoidCallback onHistory;

  /// Releases (true) or keeps (false) the pause of the first open flag.
  final ValueChanged<bool> onFlag;

  @override
  Widget build(BuildContext context) {
    final c = reportCase;
    return Padding(
      padding: const EdgeInsets.only(bottom: OurnegoSpacingTokens.sm),
      child: OurnegoContentContainer(
        child: Padding(
          padding: const EdgeInsets.all(OurnegoSpacingTokens.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(c.name, style: OurnegoTextStyles.body)),
                  if (c.isAppeal)
                    Container(
                      key: const Key('reportCaseAppealMark'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: OurnegoColorTokens.warning.withValues(
                          alpha: 0.18,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Apelación',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
              Text(c.address, style: OurnegoTextStyles.caption),
              const SizedBox(height: OurnegoSpacingTokens.xs),
              Text(
                c.isHidden
                    ? 'Oculta por reportes · ${_people(c.reporters)}'
                    : 'Publicada con reportes abiertos · ${_people(c.reporters)}',
                key: const Key('reportCaseSummary'),
                style: OurnegoTextStyles.bodyCompact,
              ),
              for (final reason in c.reasons) ...[
                const SizedBox(height: OurnegoSpacingTokens.xs),
                Text(
                  '${reason.reason?.label ?? 'Otro'} (${reason.count})',
                  style: OurnegoTextStyles.bodyCompact,
                ),
                for (final note in reason.notes)
                  Text('“$note”', style: OurnegoTextStyles.caption),
              ],
              for (final flag in c.flags) ...[
                const SizedBox(height: OurnegoSpacingTokens.xs),
                Text(
                  'Posible anillo de votos: ${abuseSignalLabel(flag.signal)}. '
                  'La verificación está en pausa.',
                  key: const Key('reportCaseFlag'),
                  style: OurnegoTextStyles.bodyCompact,
                ),
              ],
              const SizedBox(height: OurnegoSpacingTokens.sm),
              if (c.isOwnBusiness)
                const Text(
                  'Es tu negocio: otra persona de revisión debe resolverlo.',
                  key: Key('reportCaseOwnNotice'),
                  style: TextStyle(fontSize: 12),
                ),
              Wrap(
                spacing: OurnegoSpacingTokens.xs,
                runSpacing: OurnegoSpacingTokens.xs,
                children: [
                  if (c.flags.isNotEmpty) ...[
                    OurnegoButton.primary(
                      key: const Key('reportCaseReleaseButton'),
                      size: OurnegoButtonSize.compact,
                      label: 'Liberar pausa',
                      onPressed: enabled && !c.isOwnBusiness
                          ? () => onFlag(true)
                          : null,
                    ),
                    OurnegoButton.secondary(
                      key: const Key('reportCaseKeepButton'),
                      size: OurnegoButtonSize.compact,
                      label: 'Mantener pausa',
                      onPressed: enabled && !c.isOwnBusiness
                          ? () => onFlag(false)
                          : null,
                    ),
                  ],
                  if (c.isHidden || c.hasOpenReports) ...[
                    OurnegoButton.primary(
                      key: const Key('reportCaseDismissButton'),
                      size: OurnegoButtonSize.compact,
                      label: 'Descartar',
                      onPressed: enabled && !c.isOwnBusiness ? onDismiss : null,
                    ),
                    OurnegoButton.secondary(
                      key: const Key('reportCaseUpholdButton'),
                      size: OurnegoButtonSize.compact,
                      label: 'Confirmar y retirar',
                      onPressed: enabled && !c.isOwnBusiness ? onUphold : null,
                    ),
                  ],
                  OurnegoButton.secondary(
                    key: const Key('reportCaseHistoryButton'),
                    size: OurnegoButtonSize.compact,
                    label: 'Historial',
                    onPressed: onHistory,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _people(int n) => n == 1 ? '1 persona' : '$n personas';
}

/// What the abuse signal means, in the reviewer's words.
String abuseSignalLabel(String signal) => switch (signal) {
  'burst' => 'muchas confirmaciones en pocos minutos',
  'same_period' => 'cuentas creadas casi al mismo tiempo',
  'owner_group' => 'el mismo grupo confirma varios negocios del mismo dueño',
  _ => 'señal desconocida',
};
