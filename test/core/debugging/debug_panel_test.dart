import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/debugging/presentation/pages/debug_panel_screen.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_controller.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/motion/ournego_motion_level.dart';

void main() {
  tearDown(() => OurnegoMotion.containerTransformEnabled.value = true);

  testWidgets('the switch turns the container transform off and on', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: DebugPanel())),
    );
    final tile = find.byKey(const ValueKey('debugContainerTransformSwitch'));
    final toggle = find.descendant(of: tile, matching: find.byType(Switch));
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isTrue);

    await tester.tap(tile);
    await tester.pump();
    expect(OurnegoMotion.containerTransformEnabled.value, isFalse);
    expect(tester.widget<Switch>(toggle).value, isFalse);

    await tester.tap(tile);
    await tester.pump();
    expect(OurnegoMotion.containerTransformEnabled.value, isTrue);
  });

  testWidgets('every area opens as its own screen from the main panel', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: DebugPanel())),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('debugStatusCard')),
        matching: find.text('Sin simulación'),
      ),
      findsOneWidget,
    );
    const entries = {
      'debugOpenAccounts': 'debugTestAccounts',
      'debugOpenBusinesses': 'debugTestBusinesses',
      'debugOpenPresets': 'debugPresets',
      'debugOpenStartup': 'debugStartupSimulation',
      'debugOpenNetwork': 'debugNetworkSimulation',
      'debugOpenSession': 'debugSessionSimulation',
      'debugOpenLocation': 'debugLocationSimulation',
      'debugOpenGoogle': 'debugGoogleSimulation',
      'debugOpenSignals': 'debugRealSignals',
    };
    for (final entry in entries.entries) {
      final tile = find.byKey(ValueKey(entry.key));
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(tile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.byKey(ValueKey(entry.value)),
        findsOneWidget,
        reason: entry.key,
      );
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  });

  testWidgets('the status card lists what is simulated and resets it', (
    tester,
  ) async {
    final controller = DebugSimulationController(
      initial: const DebugSimulation(
        networkMode: NetworkMode.offline,
        persona: TestPersona.neighbor,
        accountIndex: 2,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          debugSimulationControllerProvider.overrideWithValue(controller),
        ],
        child: const MaterialApp(home: DebugPanel()),
      ),
    );
    expect(find.text('Simulación activa'), findsOneWidget);
    expect(find.text('Cuenta: Vecino 3'), findsOneWidget);
    expect(find.text('Red: Sin conexión'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('debugPanelReset')));
    await tester.pump();
    expect(controller.value.isActive, isFalse);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('debugStatusCard')),
        matching: find.text('Sin simulación'),
      ),
      findsOneWidget,
    );
  });
}
