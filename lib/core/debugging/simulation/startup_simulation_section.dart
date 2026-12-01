import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_restart_scope.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';

/// Debug panel section: pick a startup fault and restart the startup flow.
class StartupSimulationSection extends ConsumerWidget {
  const StartupSimulationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(debugSimulationControllerProvider);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          key: const ValueKey('debugStartupSimulation'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DebugDescription(
              'El fallo se aplica al reiniciar el arranque y una vez en el '
              'próximo arranque en frío.',
            ),
            DebugChoiceGroup<StartupFault>(
              values: StartupFault.values,
              selected: controller.value.startupFault,
              keyPrefix: 'debugStartupFault',
              label: (v) => v.label,
              description: (v) => v.description,
              onSelected: (v) =>
                  controller.update(controller.value.copyWith(startupFault: v)),
            ),
            const SizedBox(height: 16),
            OurnegoButton.primary(
              key: const ValueKey('debugRestartStartup'),
              label: 'Reiniciar arranque ahora',
              icon: Icons.restart_alt_rounded,
              expanded: true,
              onPressed: () => DebugRestartScope.restart(context),
            ),
          ],
        );
      },
    );
  }
}
