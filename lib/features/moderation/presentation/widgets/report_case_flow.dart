import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/features/moderation/presentation/providers/moderation_providers.dart';
import 'package:ournego/features/moderation/presentation/widgets/review_decision_flow.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';
import 'package:ournego/shared/widgets/ournego_alert_dialog.dart';
import 'package:ournego/shared/widgets/ournego_snackbars.dart';

/// Confirms a decision on a reported listing (asking for a reason when it is
/// upheld) and applies it. Returns true when the list must be refreshed: the
/// server accepted it or the case was already resolved.
Future<bool> runReportCaseResolution(
  BuildContext context,
  WidgetRef ref, {
  required ReportCase reportCase,
  required ReportCaseDecision decision,
}) async {
  String? reason;
  if (decision == ReportCaseDecision.uphold) {
    reason = await showOurnegoDialog<String>(
      context: context,
      builder: (_) => ReviewReasonDialog(
        title: 'Retirar «${reportCase.name}»',
        helper:
            'Dejará de verse en el mapa. La dueña verá este motivo y los '
            'reportes quedarán confirmados.',
        confirmLabel: 'Retirar',
      ),
    );
    if (reason == null) return false;
  } else {
    final confirmed = await showOurnegoDialog<bool>(
      context: context,
      builder: (dialogContext) => OurnegoAlertDialog(
        title: 'Descartar reportes',
        content: reportCase.isHidden
            ? '«${reportCase.name}» volverá a verse en el mapa y los reportes '
                  'quedarán descartados.'
            : 'Los reportes de «${reportCase.name}» quedarán descartados.',
        primaryAction: OurnegoDialogAction(
          key: const Key('confirmDismissReportsButton'),
          label: 'Descartar',
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        secondaryAction: OurnegoDialogAction(
          label: 'Cancelar',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
      ),
    );
    if (confirmed != true) return false;
  }
  if (!context.mounted) return false;

  final result = await ref.read(resolveReportCaseUsecaseProvider)(
    businessId: reportCase.businessId,
    decision: decision,
    reason: reason,
  );
  if (!context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  return result.fold(
    (failure) {
      messenger.showSnackBar(
        OurnegoSnackbars.info(context, reviewFailureMessage(failure)),
      );
      return failure is ModerationStaleFailure;
    },
    (_) {
      messenger.showSnackBar(
        OurnegoSnackbars.info(
          context,
          decision == ReportCaseDecision.uphold
              ? 'Ficha retirada.'
              : 'Reportes descartados.',
        ),
      );
      return true;
    },
  );
}
