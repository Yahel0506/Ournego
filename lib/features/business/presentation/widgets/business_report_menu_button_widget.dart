import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/auth/presentation/providers/auth_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_report_dialog_widget.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';
import 'package:ournego/shared/widgets/ournego_brick_group.dart';
import 'package:ournego/shared/widgets/ournego_dialog_surface.dart';
import 'package:ournego/shared/widgets/ournego_snackbars.dart';

/// "More" button of the business sheet: opens a small menu with "Compartir"
/// and, for signed-in visitors, "Reportar negocio", which leads to the reasons
/// dialog.
///
/// Guests and the business owner only get "Compartir". Hiding the report entry
/// is only a convenience: the server rejects a report from the owner anyway.
class BusinessReportMenuButtonWidget extends ConsumerWidget {
  final String businessId;
  final String ownerId;
  final VoidCallback onShare;

  const BusinessReportMenuButtonWidget({
    super.key,
    required this.businessId,
    required this.ownerId,
    required this.onShare,
  });

  Future<void> _open(
    BuildContext context,
    ContainerTransformOriginController origin, {
    required bool canReport,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final chose = await showOurnegoMenu<_MoreChoice>(
      context: context,
      origin: origin,
      builder: (_) => _MoreMenu(canReport: canReport),
    );
    if (chose == _MoreChoice.share) {
      onShare();
      return;
    }
    if (chose != _MoreChoice.report || !context.mounted) return;
    final sent = await showBusinessReportDialog(
      context,
      businessId: businessId,
    );
    if (!sent || !context.mounted) return;
    // Plain confirmation: nothing about how reports are processed.
    messenger?.showSnackBar(
      OurnegoSnackbars.success(
        context,
        'Recibimos tu reporte. Gracias por avisarnos.',
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    final canReport = userId != null && userId != ownerId;

    return Padding(
      padding: const EdgeInsets.only(right: OurnegoSpacingTokens.xs),
      child: ContainerTransformTrigger(
        radius: OurnegoRadiusTokens.lg,
        builder: (context, origin) => OurnegoIconButton(
          key: const ValueKey('businessMoreButton'),
          tone: OurnegoButtonTone.tonal,
          outlined: true,
          size: OurnegoIconButtonSize.s32,
          radius: OurnegoRadiusTokens.lg,
          icon: Icons.more_horiz_rounded,
          semanticLabel: 'Más opciones',
          onPressed: () => _open(context, origin, canReport: canReport),
        ),
      ),
    );
  }
}

enum _MoreChoice { share, report }

class _MoreMenu extends StatelessWidget {
  const _MoreMenu({required this.canReport});

  final bool canReport;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OurnegoSpacingTokens.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Material(
            type: MaterialType.transparency,
            child: OurnegoDialogSurface(
              customHorizontalPadding: OurnegoSpacingTokens.sm,
              customVerticalPadding: OurnegoSpacingTokens.sm,
              child: OurnegoBrickGroup(
                bricks: [
                  OurnegoBrick(
                    key: const ValueKey('businessShareMenuEntry'),
                    icon: Icons.share_rounded,
                    label: 'Compartir',
                    onTap: () => Navigator.of(context).pop(_MoreChoice.share),
                  ),
                  if (canReport)
                    OurnegoBrick(
                      key: const ValueKey('businessReportMenuEntry'),
                      icon: Icons.flag_outlined,
                      label: 'Reportar negocio',
                      color: colorScheme.error,
                      onTap: () =>
                          Navigator.of(context).pop(_MoreChoice.report),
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
