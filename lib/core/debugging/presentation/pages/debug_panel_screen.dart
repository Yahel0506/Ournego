import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ournego/core/debugging/presentation/pages/button_gallery_screen.dart';
import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_restart_scope.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/debugging/simulation/google_simulation_section.dart';
import 'package:ournego/core/debugging/simulation/location_simulation_section.dart';
import 'package:ournego/core/debugging/simulation/network_simulation_section.dart';
import 'package:ournego/core/debugging/simulation/presets_section.dart';
import 'package:ournego/core/debugging/simulation/real_signals_card.dart';
import 'package:ournego/core/debugging/simulation/session_simulation_section.dart';
import 'package:ournego/core/debugging/simulation/startup_simulation_section.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world_section.dart';
import 'package:ournego/core/motion/ournego_motion_level.dart';
import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_brick_group.dart';

/// What the simulation currently overrides, one line each. Empty when the app
/// runs for real.
List<String> activeSimulationLines(DebugSimulation sim, TestWorld world) => [
  if (sim.persona.isSimulated)
    'Cuenta: ${testAccountSummary(sim, world)}'
  else if (sim.showTestBusinesses)
    'Negocios de prueba visibles en el mapa',
  if (sim.startupFault != StartupFault.none)
    'Arranque: ${sim.startupFault.label}',
  if (sim.networkMode != NetworkMode.real) 'Red: ${sim.networkMode.label}',
  if (sim.locationMode != LocationMode.real)
    'Ubicación: ${sim.locationMode.label}',
  if (sim.googleOutcome != GoogleOutcome.real)
    'Google: ${sim.googleOutcome.label}',
];

/// Entry point of the debug tools. Each area opens as its own screen.
class DebugPanel extends ConsumerWidget {
  const DebugPanel({super.key});

  Future<void> resetOnboarding(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('hasSeenOnboarding', false);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('hasSeenOnboarding = false')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDebugMode) {
      return const SizedBox.shrink();
    }

    final controller = ref.watch(debugSimulationControllerProvider);
    final world = ref.watch(testWorldProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Panel de debug')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([controller, world]),
          builder: (context, _) {
            final sim = controller.value;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                OurnegoSpacingTokens.sm,
                0,
                OurnegoSpacingTokens.sm,
                OurnegoSpacingTokens.lg,
              ),
              children: [
                _StatusCard(
                  lines: activeSimulationLines(sim, world),
                  onReset: () {
                    final needsRestart = sim.startupFault != StartupFault.none;
                    controller.update(const DebugSimulation());
                    if (needsRestart) DebugRestartScope.restart(context);
                  },
                ),
                const DebugSectionCaption('Cuentas y negocios de prueba'),
                OurnegoBrickGroup(
                  bricks: [
                    OurnegoBrick(
                      key: const ValueKey('debugOpenAccounts'),
                      icon: Icons.switch_account_rounded,
                      label: 'Cuentas de prueba',
                      subtitle: testAccountSummary(sim, world),
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Cuentas de prueba',
                        child: const TestAccountsSection(),
                      ),
                    ),
                    OurnegoBrick(
                      key: const ValueKey('debugOpenBusinesses'),
                      icon: Icons.storefront_rounded,
                      label: 'Negocios de prueba',
                      subtitle: sim.showTestBusinesses
                          ? '5 negocios visibles en el mapa'
                          : '5 negocios, ocultos en el mapa',
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Negocios de prueba',
                        child: const TestBusinessesSection(),
                      ),
                    ),
                  ],
                ),
                const DebugSectionCaption('Simulación del entorno'),
                OurnegoBrickGroup(
                  bricks: [
                    OurnegoBrick(
                      key: const ValueKey('debugOpenPresets'),
                      icon: Icons.playlist_play_rounded,
                      label: 'Escenarios de OUR-140',
                      subtitle: 'Seis recorridos de falla en un toque',
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Escenarios de OUR-140',
                        child: SimulationPresetsSection(),
                      ),
                    ),
                    OurnegoBrick(
                      key: const ValueKey('debugOpenStartup'),
                      icon: Icons.power_settings_new_rounded,
                      label: 'Arranque',
                      subtitle: sim.startupFault.label,
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Arranque',
                        child: const StartupSimulationSection(),
                      ),
                    ),
                    OurnegoBrick(
                      key: const ValueKey('debugOpenNetwork'),
                      icon: Icons.wifi_rounded,
                      label: 'Red',
                      subtitle: sim.networkMode.label,
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Red',
                        child: const NetworkSimulationSection(),
                      ),
                    ),
                    OurnegoBrick(
                      key: const ValueKey('debugOpenSession'),
                      icon: Icons.lock_clock_rounded,
                      label: 'Sesión',
                      subtitle: 'Vencer la sesión actual',
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Sesión',
                        child: SessionSimulationSection(),
                      ),
                    ),
                    OurnegoBrick(
                      key: const ValueKey('debugOpenLocation'),
                      icon: Icons.my_location_rounded,
                      label: 'Ubicación',
                      subtitle: sim.locationMode.label,
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Ubicación',
                        child: const LocationSimulationSection(),
                      ),
                    ),
                    OurnegoBrick(
                      key: const ValueKey('debugOpenGoogle'),
                      icon: Icons.account_circle_outlined,
                      label: 'Inicio con Google',
                      subtitle: sim.googleOutcome.label,
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Inicio con Google',
                        child: const GoogleSimulationSection(),
                      ),
                    ),
                  ],
                ),
                const DebugSectionCaption('Diagnóstico'),
                OurnegoBrickGroup(
                  bricks: [
                    OurnegoBrick(
                      key: const ValueKey('debugOpenSignals'),
                      icon: Icons.monitor_heart_outlined,
                      label: 'Señales reales',
                      subtitle: 'Qué reporta de verdad el dispositivo',
                      chevron: true,
                      onTap: () => openDebugSubmenu(
                        context,
                        title: 'Señales reales',
                        child: const RealSignalsCard(),
                      ),
                    ),
                  ],
                ),
                const DebugSectionCaption('Herramientas'),
                ValueListenableBuilder<bool>(
                  valueListenable: OurnegoMotion.containerTransformEnabled,
                  builder: (context, enabled, _) => OurnegoBrickGroup(
                    bricks: [
                      OurnegoBrick(
                        key: const ValueKey('debugResetOnboarding'),
                        icon: Icons.refresh_rounded,
                        label: 'Reiniciar onboarding',
                        subtitle: 'Establece hasSeenOnboarding = false',
                        onTap: () => resetOnboarding(context),
                      ),
                      OurnegoBrick(
                        key: const ValueKey('debugButtonGalleryTile'),
                        icon: Icons.smart_button_rounded,
                        label: 'Galería de botones',
                        subtitle: 'QA visual de la familia de botones',
                        chevron: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ButtonGalleryScreen(),
                          ),
                        ),
                      ),
                      OurnegoBrick(
                        key: const ValueKey('debugContainerTransformSwitch'),
                        icon: Icons.open_in_full_rounded,
                        label: 'Container transform',
                        subtitle:
                            'Apagado: las ventanas solo hacen un fundido corto',
                        onTap: () =>
                            OurnegoMotion.containerTransformEnabled.value =
                                !enabled,
                        trailing: Switch(
                          value: enabled,
                          onChanged: (value) =>
                              OurnegoMotion.containerTransformEnabled.value =
                                  value,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.lines, required this.onReset});

  final List<String> lines;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = lines.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: OurnegoSpacingTokens.xs),
      child: Material(
        key: const ValueKey('debugStatusCard'),
        color: active
            ? Color.alphaBlend(
                scheme.tertiary.withValues(alpha: 0.16),
                scheme.surface,
              )
            : Color.alphaBlend(
                scheme.onSurface.withValues(alpha: 0.07),
                scheme.surface,
              ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    active
                        ? Icons.science_rounded
                        : Icons.check_circle_outline_rounded,
                    color: active ? scheme.tertiary : scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      active ? 'Simulación activa' : 'Sin simulación',
                      style: OurnegoTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!active)
                Text(
                  'La app usa tu sesión, tu red y tu ubicación reales.',
                  style: OurnegoTextStyles.bodyCompact,
                )
              else ...[
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(line, style: OurnegoTextStyles.bodyCompact),
                  ),
                const SizedBox(height: 8),
                OurnegoButton.secondary(
                  key: const ValueKey('debugPanelReset'),
                  label: 'Restablecer todo',
                  icon: Icons.layers_clear_rounded,
                  size: OurnegoButtonSize.compact,
                  onPressed: onReset,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
