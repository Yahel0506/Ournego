import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_controller.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_image_server.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';

// LAYER 1: Datasources
/// Overridden in `main` with the controller loaded from storage. The default
/// is an in-memory controller so widgets and tests work without an override.
final debugSimulationControllerProvider = Provider<DebugSimulationController>((
  ref,
) {
  final controller = DebugSimulationController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Serves the test listings' pictures on loopback. Overridden in `main` with a
/// server that is already listening, so the URLs are valid from the start.
final testImageServerProvider = Provider<TestImageServer>((ref) {
  final server = TestImageServer();
  ref.onDispose(server.stop);
  return server;
});

/// In-memory backend of the test accounts and fake businesses. Lives as long
/// as the app scope, so a restart through [DebugRestartScope] resets it.
final testWorldProvider = Provider<TestWorld>((ref) {
  final world = TestWorld(imageServer: ref.watch(testImageServerProvider));
  ref.onDispose(world.dispose);
  return world;
});

// LAYER 4: State
/// The active simulation as a value that providers can watch: it rebuilds its
/// dependents whenever the panel changes anything.
final debugSimulationValueProvider = Provider<DebugSimulation>((ref) {
  final controller = ref.watch(debugSimulationControllerProvider);
  void onChange() => ref.invalidateSelf();
  controller.addListener(onChange);
  ref.onDispose(() => controller.removeListener(onChange));
  return controller.value;
});
