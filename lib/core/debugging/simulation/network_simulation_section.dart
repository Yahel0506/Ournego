import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';

/// Debug panel section: picks the simulated network. Applies immediately.
class NetworkSimulationSection extends ConsumerWidget {
  const NetworkSimulationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(debugSimulationControllerProvider);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          key: const ValueKey('debugNetworkSimulation'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DebugDescription(
              'Se aplica al instante y también en el próximo arranque en '
              'frío (una vez).',
            ),
            DebugChoiceGroup<NetworkMode>(
              values: NetworkMode.values,
              selected: controller.value.networkMode,
              keyPrefix: 'debugNetworkMode',
              label: (v) => v.label,
              description: (v) => v.description,
              onSelected: (v) =>
                  controller.update(controller.value.copyWith(networkMode: v)),
            ),
          ],
        );
      },
    );
  }
}
