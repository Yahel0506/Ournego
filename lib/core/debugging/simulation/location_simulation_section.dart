import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';

/// Debug panel section: picks the simulated location state. Applies live.
class LocationSimulationSection extends ConsumerWidget {
  const LocationSimulationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(debugSimulationControllerProvider);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          key: const ValueKey('debugLocationSimulation'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DebugDescription(
              'Sustituye el permiso, el GPS y sus diálogos del sistema. Los '
              'modos "acepta" pasan a Concedida cuando la app lo pide.',
            ),
            DebugChoiceGroup<LocationMode>(
              values: LocationMode.values,
              selected: controller.value.locationMode,
              keyPrefix: 'debugLocationMode',
              label: (v) => v.label,
              description: (v) => v.description,
              onSelected: (v) =>
                  controller.update(controller.value.copyWith(locationMode: v)),
            ),
          ],
        );
      },
    );
  }
}
