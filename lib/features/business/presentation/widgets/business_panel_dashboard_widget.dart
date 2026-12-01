import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ournego/core/routing/route_names.dart';
import 'package:ournego/features/auth/presentation/providers/auth_providers.dart';
import 'package:ournego/features/map/presentation/providers/map_providers.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_header.dart';
import 'package:ournego/features/business/presentation/widgets/business_open_reports_notice_widget.dart';
import 'package:ournego/features/business/presentation/widgets/business_verification_progress_card_widget.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_background.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_loading.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_name_row.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_shortcuts.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_stats.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_status_badge.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_review_status_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_states.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_alert_dialog.dart';
import 'package:ournego/shared/widgets/ournego_snackbars.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';

class BusinessPanelDashboardWidget extends ConsumerStatefulWidget {
  const BusinessPanelDashboardWidget({super.key});

  @override
  ConsumerState<BusinessPanelDashboardWidget> createState() =>
      _BusinessPanelDashboardWidgetState();
}

class _BusinessPanelDashboardWidgetState
    extends ConsumerState<BusinessPanelDashboardWidget> {
  bool _isSaving = false;

  Future<void> _requestReview(OwnedBusinessProfile business) async {
    final didConfirm = await showOurnegoDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return OurnegoAlertDialog(
          title: 'Enviar a revisión',
          content:
              'Revisaremos tu negocio antes de publicarlo en el mapa. '
              'Mientras tanto no será visible para otras personas.',
          primaryAction: OurnegoDialogAction(
            label: 'Enviar',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          secondaryAction: OurnegoDialogAction(
            label: 'Cancelar',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
        );
      },
    );
    if (didConfirm != true || !mounted || _isSaving) return;

    setState(() => _isSaving = true);
    final result = await ref
        .read(submitBusinessForReviewUsecaseProvider)
        .call(businessId: business.id);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ref.invalidate(ownedBusinessProvider);
    ref.invalidate(prefetchedBusinessProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      OurnegoSnackbars.info(
        context,
        result.isRight()
            ? 'Solicitud enviada. Te mostraremos aquí el resultado de la '
                  'revisión.'
            : 'No se pudo enviar la solicitud. Intenta nuevamente.',
      ),
    );
  }

  Future<void> _appeal(OwnedBusinessProfile business) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final result = await ref
        .read(appealBusinessReviewUsecaseProvider)
        .call(businessId: business.id);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ref.invalidate(ownedBusinessProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      OurnegoSnackbars.info(
        context,
        result.isRight()
            ? 'Pedimos que revisen tu negocio. Te mostraremos aquí el '
                  'resultado.'
            : 'No se pudo enviar la solicitud. Intenta nuevamente.',
      ),
    );
  }

  void _comingSoon(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(OurnegoSnackbars.info(context, message));
  }

  @override
  Widget build(BuildContext context) {
    final isLogged = ref.watch(authSessionStatusProvider);
    final padding = MediaQuery.paddingOf(context);
    final ownedBusinessAsync = ref.watch(ownedBusinessProvider);
    // The status badge follows the database: refetch when a reviewer (or the
    // server) changes the listing's review state.
    ref.listen<AsyncValue<String?>>(ownedBusinessReviewStateProvider, (
      previous,
      next,
    ) {
      if (previous == null || !previous.hasValue || !next.hasValue) return;
      if (previous.value == next.value) return;
      ref.invalidate(ownedBusinessProvider);
      ref.invalidate(prefetchedBusinessProvider);
    });
    final ownedBusiness = ownedBusinessAsync.value;
    // The design places the pill at 40 px; never above the status bar.
    final headerTop = padding.top > 40 ? padding.top : 40.0;

    return Scaffold(
      body: Stack(
        children: [
          // Backdrop and content scroll as one surface.
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: BusinessPanelBackground(
                          photoUrl: ownedBusiness?.images.firstOrNull,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          headerTop + 140,
                          24,
                          88 + padding.bottom,
                        ),
                        child: ownedBusinessAsync.when(
                          // A refresh keeps the content: no flash of skeleton.
                          skipLoadingOnReload: true,
                          loading: () => const BusinessPanelSkeleton(),
                          error: (error, stackTrace) => BusinessPanelErrorState(
                            onRetry: () =>
                                ref.invalidate(ownedBusinessProvider),
                          ),
                          data: (business) {
                            if (business == null) {
                              return const BusinessPanelEmptyState();
                            }
                            return _content(business);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: headerTop,
            child: BusinessPanelHeader(isLogged: isLogged),
          ),
          if (_isSaving)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x55000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }

  Widget _content(OwnedBusinessProfile business) {
    // Fetch the public listing ahead so "see as a customer" opens instantly.
    ref.watch(prefetchedBusinessProvider(business.id));
    final status = business.reviewStatus;
    Widget reveal(int index, Widget child) =>
        BusinessPanelReveal(index: index, child: child);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        reveal(0, BusinessPanelStatusBadge(status: status)),
        const SizedBox(height: 10),
        reveal(
          1,
          BusinessPanelNameRow(
            businessId: business.id,
            name: business.name,
            verified: business.verifiedAt != null,
          ),
        ),
        if (status == BusinessReviewStatus.approved) ...[
          const SizedBox(height: 16),
          BusinessVerificationProgressCard(businessId: business.id),
          if (ref.watch(businessOpenReportSummaryProvider(business.id)).value
              case final summary?) ...[
            const SizedBox(height: 16),
            BusinessOpenReportsNotice(
              summary: summary,
              appealRequestedAt: business.appealRequestedAt,
              onAppeal: _isSaving ? null : () => _appeal(business),
            ),
          ],
        ],
        if (status != BusinessReviewStatus.approved) ...[
          const SizedBox(height: 16),
          reveal(
            2,
            BusinessPanelReviewStatusCard(
              ownedBusiness: business,
              onRequestReview: _isSaving
                  ? null
                  : () => _requestReview(business),
              onAppeal: _isSaving ? null : () => _appeal(business),
              reportReasons: status == BusinessReviewStatus.underReview
                  ? (ref
                            .watch(
                              businessOpenReportSummaryProvider(business.id),
                            )
                            .value
                            ?.keys
                            .toList() ??
                        const [])
                  : const [],
            ),
          ),
        ],
        const SizedBox(height: 18),
        reveal(3, BusinessPanelStats(businessId: business.id)),
        const SizedBox(height: 18),
        reveal(
          4,
          OurnegoButton.primary(
            key: const Key('editBusinessButton'),
            size: OurnegoButtonSize.large,
            expanded: true,
            label: 'Editar mi negocio',
            icon: Icons.edit_outlined,
            trailingIcon: Icons.chevron_right_rounded,
            onPressed: () => context.push(BusinessRoutes.edit),
          ),
        ),
        const SizedBox(height: 18),
        reveal(
          5,
          BusinessPanelShortcuts(
            onCatalogTap: () =>
                _comingSoon('Catálogo estará disponible pronto.'),
            onCenterTap: () =>
                _comingSoon('Mi centro se habilitará en la siguiente fase.'),
          ),
        ),
      ],
    );
  }
}
