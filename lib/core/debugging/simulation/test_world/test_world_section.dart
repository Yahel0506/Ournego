import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/features/business/domain/entities/business_confirmation_answer.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_brick_group.dart';

const _defaultOwnerBusiness = 'debug-biz-1';

/// Label of the account of [persona] number [index] (from 0).
String testAccountLabel(TestPersona persona, int index) =>
    '${persona == TestPersona.neighbor ? 'Vecino' : 'Administrador'} '
    '${index + 1}';

/// Short description of the account the app is signed in with, for summaries.
String testAccountSummary(DebugSimulation simulation, TestWorld world) {
  switch (simulation.persona) {
    case TestPersona.real:
      return 'Mi cuenta real';
    case TestPersona.owner:
      final id = simulation.ownerBusinessId ?? _defaultOwnerBusiness;
      return 'Dueño de ${world.byId(id)?.name ?? id}';
    case TestPersona.reviewer:
      return testAccountLabel(
        TestPersona.reviewer,
        simulation.accountNumber(testReviewerCount) - 1,
      );
    case TestPersona.neighbor:
      return testAccountLabel(
        TestPersona.neighbor,
        simulation.accountNumber(testNeighborCount) - 1,
      );
  }
}

/// Debug panel screen: which test account the app pretends to be signed in
/// with. Accounts exist only in memory and never reach the server.
class TestAccountsSection extends ConsumerWidget {
  const TestAccountsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(debugSimulationControllerProvider);
    final world = ref.watch(testWorldProvider);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, world]),
      builder: (context, _) {
        final simulation = controller.value;
        final persona = simulation.persona;

        void select(TestPersona next) => controller.update(
          simulation.copyWith(
            persona: next,
            ownerBusinessId:
                simulation.ownerBusinessId ?? _defaultOwnerBusiness,
            // An account only makes sense with the fake listings around.
            showTestBusinesses: next.isSimulated
                ? true
                : simulation.showTestBusinesses,
          ),
        );

        final accountCount = switch (persona) {
          TestPersona.neighbor => testNeighborCount,
          TestPersona.reviewer => testReviewerCount,
          _ => 0,
        };

        return Column(
          key: const ValueKey('debugTestAccounts'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DebugDescription(
              'La app se comporta como si hubieras iniciado sesión con la '
              'cuenta elegida. «Cerrar sesión» vuelve a tu cuenta real. Las '
              'cuentas no tocan el servidor.',
            ),
            OurnegoBrickGroup(
              bricks: [
                for (final option in TestPersona.values)
                  OurnegoBrick(
                    key: ValueKey('debugPersona-${option.name}'),
                    label: option.label,
                    subtitle: option.description,
                    selected: option == persona,
                    onTap: () => select(option),
                  ),
              ],
            ),
            if (accountCount > 0) ...[
              DebugSectionCaption(
                persona == TestPersona.neighbor ? 'Vecino' : 'Administrador',
              ),
              OurnegoBrickGroup(
                bricks: [
                  for (var i = 0; i < accountCount; i++)
                    OurnegoBrick(
                      key: ValueKey('debugAccount-${persona.name}-$i'),
                      label: testAccountLabel(persona, i),
                      selected: simulation.accountIndex == i,
                      onTap: () => controller.update(
                        simulation.copyWith(accountIndex: i),
                      ),
                    ),
                ],
              ),
            ],
            if (persona == TestPersona.owner) ...[
              const DebugSectionCaption('Dueño de cuál negocio'),
              OurnegoBrickGroup(
                bricks: [
                  for (final b in world.businesses)
                    OurnegoBrick(
                      key: ValueKey('debugOwnerBusiness-${b.id}'),
                      label: b.name,
                      subtitle: b.scenario,
                      selected:
                          b.id ==
                          (simulation.ownerBusinessId ?? _defaultOwnerBusiness),
                      onTap: () => controller.update(
                        simulation.copyWith(ownerBusinessId: b.id),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Debug panel screen: the five fake businesses, their visibility on the map
/// and the controls that simulate other neighbours and the passing of time.
class TestBusinessesSection extends ConsumerWidget {
  const TestBusinessesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(debugSimulationControllerProvider);
    final world = ref.watch(testWorldProvider);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, world]),
      builder: (context, _) {
        final simulation = controller.value;
        void toggle() => controller.update(
          simulation.copyWith(
            showTestBusinesses: !simulation.showTestBusinesses,
          ),
        );
        return Column(
          key: const ValueKey('debugTestBusinesses'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DebugDescription(
              'Cinco negocios que existen solo en esta app debug, en memoria. '
              'Se reinician al cerrarla. Las pantallas son las reales.',
            ),
            OurnegoBrickGroup(
              bricks: [
                OurnegoBrick(
                  key: const ValueKey('debugShowTestBusinesses'),
                  label: 'Mostrar en el mapa',
                  subtitle: 'Alrededor de Ciudad Guzmán, junto a los reales.',
                  onTap: toggle,
                  trailing: Switch(
                    value: simulation.showTestBusinesses,
                    onChanged: (_) => toggle(),
                  ),
                ),
              ],
            ),
            const DebugSectionCaption('Tiempo y mundo'),
            Row(
              children: [
                Expanded(
                  child: OurnegoButton.tonal(
                    key: const ValueKey('debugAdvanceWeek'),
                    label: 'Avanzar 7 días',
                    icon: Icons.fast_forward_rounded,
                    size: OurnegoButtonSize.compact,
                    expanded: true,
                    onPressed: () => world.advanceDays(7),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OurnegoButton.secondary(
                    key: const ValueKey('debugResetWorld'),
                    label: 'Restablecer',
                    icon: Icons.restart_alt_rounded,
                    size: OurnegoButtonSize.compact,
                    expanded: true,
                    onPressed: world.reset,
                  ),
                ),
              ],
            ),
            const DebugSectionCaption('Negocios'),
            for (final b in world.businesses) ...[
              _BusinessCard(business: b),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}

class _BusinessCard extends ConsumerWidget {
  const _BusinessCard({required this.business});

  final TestBusiness business;

  String _statusLabel(BusinessReviewStatus status) => switch (status) {
    BusinessReviewStatus.approved => 'Publicado',
    BusinessReviewStatus.underReview => 'Oculto por reportes',
    BusinessReviewStatus.pending => 'En revisión',
    BusinessReviewStatus.rejected => 'Rechazado',
    BusinessReviewStatus.withdrawn => 'Retirado',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final world = ref.watch(testWorldProvider);
    final scheme = Theme.of(context).colorScheme;
    final b = business;
    final facts = [
      _statusLabel(b.status),
      '${world.yesCount(b)}/${world.rule.confirmations} confirmaciones',
      if (world.noCount(b) > 0) '${world.noCount(b)} "no existe"',
      if (world.openReports(b) > 0) '${world.openReports(b)} reportes abiertos',
      if (b.verifiedAt != null) 'con marca',
      if (b.paused) 'verificación pausada',
      if (b.appealRequestedAt != null) 'apelado',
    ].join(' · ');

    return Material(
      key: ValueKey('debugTestBusiness-${b.id}'),
      color: Color.alphaBlend(
        scheme.onSurface.withValues(alpha: 0.07),
        scheme.surface,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(b.name, style: OurnegoTextStyles.body),
            const SizedBox(height: 2),
            Text(
              b.scenario,
              style: OurnegoTextStyles.caption.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 6),
            Text(facts, style: OurnegoTextStyles.bodyCompact),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 0,
              children: [
                OurnegoButton.text(
                  key: ValueKey('debugAddYes-${b.id}'),
                  label: '+1 confirma',
                  size: OurnegoButtonSize.small,
                  onPressed: () => world.addOtherAnswer(
                    b.id,
                    BusinessConfirmationAnswer.yes,
                  ),
                ),
                OurnegoButton.text(
                  key: ValueKey('debugAddNo-${b.id}'),
                  label: '+1 no existe',
                  size: OurnegoButtonSize.small,
                  onPressed: () => world.addOtherAnswer(
                    b.id,
                    BusinessConfirmationAnswer.noExists,
                  ),
                ),
                OurnegoButton.text(
                  key: ValueKey('debugAddReport-${b.id}'),
                  label: '+1 reporte',
                  size: OurnegoButtonSize.small,
                  onPressed: () => world.addOtherReport(
                    b.id,
                    BusinessReportReason.inappropriate,
                  ),
                ),
                OurnegoButton.text(
                  key: ValueKey('debugRaiseFlag-${b.id}'),
                  label: 'Señal de anillo',
                  size: OurnegoButtonSize.small,
                  onPressed: () => world.raiseFlag(b.id),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
