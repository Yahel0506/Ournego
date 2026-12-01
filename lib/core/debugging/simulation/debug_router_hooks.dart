import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';

/// What the router needs so a simulated account is a signed-in session.
class DebugRouterHooks {
  const DebugRouterHooks({
    required this.authStateChanges,
    required this.currentSessionUserId,
  });

  /// Real auth events plus a tick whenever the simulation changes, so the
  /// guards run again when the panel switches account.
  final Stream<dynamic> authStateChanges;

  /// The simulated account's id, or the real session's.
  final String? Function() currentSessionUserId;
}

/// Debug builds only. Reads the simulation from the scope above [context].
DebugRouterHooks debugRouterHooks(BuildContext context) {
  final controller = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(debugSimulationControllerProvider);
  late final StreamController<dynamic> merged;
  StreamSubscription<dynamic>? real;
  void onChange() => merged.add(null);
  merged = StreamController<dynamic>.broadcast(
    onListen: () {
      controller.addListener(onChange);
      try {
        real = Supabase.instance.client.auth.onAuthStateChange.listen(
          merged.add,
          onError: (_) {},
        );
      } catch (_) {}
    },
    onCancel: () {
      controller.removeListener(onChange);
      real?.cancel();
    },
  );
  return DebugRouterHooks(
    authStateChanges: merged.stream,
    currentSessionUserId: () {
      final simulated = testPersonaUserId(controller.value);
      if (simulated != null) return simulated;
      try {
        return Supabase.instance.client.auth.currentSession?.user.id;
      } catch (_) {
        return null;
      }
    },
  );
}
