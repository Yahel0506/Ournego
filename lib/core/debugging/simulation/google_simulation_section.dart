import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';

/// Debug panel section: picks how the next Google sign-in ends.
class GoogleSimulationSection extends ConsumerWidget {
  const GoogleSimulationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(debugSimulationControllerProvider);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          key: const ValueKey('debugGoogleSimulation'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DebugDescription(
              'Afecta al próximo intento de iniciar sesión con Google. El éxito '
              'no se puede simular: necesita un token real.',
            ),
            DebugChoiceGroup<GoogleOutcome>(
              values: GoogleOutcome.values,
              selected: controller.value.googleOutcome,
              keyPrefix: 'debugGoogleOutcome',
              label: (v) => v.label,
              description: (v) => v.description,
              onSelected: (v) => controller.update(
                controller.value.copyWith(googleOutcome: v),
              ),
            ),
          ],
        );
      },
    );
  }
}
