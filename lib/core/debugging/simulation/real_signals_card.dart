import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/presentation/widgets/debug_panel_widgets.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/debugging/simulation/real_signals.dart';
import 'package:ournego/core/location/location_access_status.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_brick_group.dart';

String locationStatusLabel(LocationAccessStatus status) => switch (status) {
  LocationAccessStatus.granted => 'concedida',
  LocationAccessStatus.permissionDenied => 'denegada',
  LocationAccessStatus.permissionDeniedForever => 'denegada para siempre',
  LocationAccessStatus.serviceDisabled => 'GPS apagado',
  LocationAccessStatus.unavailable => 'no disponible',
};

/// What is really happening, next to which values the simulation overrides.
class RealSignalsCard extends ConsumerStatefulWidget {
  const RealSignalsCard({super.key});

  @override
  ConsumerState<RealSignalsCard> createState() => _RealSignalsCardState();
}

class _RealSignalsCardState extends ConsumerState<RealSignalsCard> {
  late Future<RealSignals> _signals = ref.read(realSignalsReaderProvider)();

  void _refresh() {
    final next = ref.read(realSignalsReaderProvider)();
    setState(() {
      _signals = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(debugSimulationControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      key: const ValueKey('debugRealSignals'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DebugDescription(
          'Lo que el dispositivo y el backend reportan de verdad. «≠ simulado» '
          'marca lo que la simulación sobrescribe.',
        ),
        FutureBuilder<RealSignals>(
          future: _signals,
          builder: (context, snapshot) {
            final signals = snapshot.data;
            if (signals == null) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: LinearProgressIndicator(),
              );
            }
            return ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final sim = controller.value;
                OurnegoBrick brick(
                  String name,
                  String real,
                  String? simulated,
                ) {
                  return OurnegoBrick(
                    label: name,
                    subtitle: simulated == null
                        ? real
                        : '$real\n≠ simulado: $simulated',
                    onTap: null,
                    trailing: simulated == null
                        ? null
                        : Icon(
                            Icons.compare_arrows_rounded,
                            color: scheme.tertiary,
                          ),
                  );
                }

                return OurnegoBrickGroup(
                  bricks: [
                    brick(
                      'Supabase',
                      signals.supabaseReady ? 'inicializado' : 'sin iniciar',
                      sim.startupFault != StartupFault.none
                          ? sim.startupFault.label
                          : null,
                    ),
                    brick(
                      'Sesión',
                      signals.hasSession ? 'activa' : 'sin sesión',
                      null,
                    ),
                    brick(
                      'Red del dispositivo',
                      switch (signals.deviceOnline) {
                        true => 'con red',
                        false => 'sin red',
                        null => 'desconocida',
                      },
                      sim.networkMode != NetworkMode.real
                          ? sim.networkMode.label
                          : null,
                    ),
                    brick(
                      'Ubicación',
                      locationStatusLabel(signals.location),
                      sim.locationMode != LocationMode.real
                          ? sim.locationMode.label
                          : null,
                    ),
                    brick(
                      'Google',
                      'sin señal propia',
                      sim.googleOutcome != GoogleOutcome.real
                          ? sim.googleOutcome.label
                          : null,
                    ),
                  ],
                );
              },
            );
          },
        ),
        const SizedBox(height: 16),
        OurnegoButton.secondary(
          key: const ValueKey('debugRefreshSignals'),
          label: 'Actualizar',
          icon: Icons.refresh_rounded,
          expanded: true,
          onPressed: _refresh,
        ),
      ],
    );
  }
}
