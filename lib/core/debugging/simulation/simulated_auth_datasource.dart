import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_controller.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:ournego/features/auth/data/models/user_model.dart';

/// The error the real Google flow raises for [outcome], or null for `real`.
Object? simulatedGoogleErrorFor(GoogleOutcome outcome) => switch (outcome) {
  GoogleOutcome.real => null,
  GoogleOutcome.canceled => const gsi.GoogleSignInException(
    code: gsi.GoogleSignInExceptionCode.canceled,
  ),
  GoogleOutcome.unavailable => const gsi.GoogleSignInException(
    code: gsi.GoogleSignInExceptionCode.clientConfigurationError,
  ),
  GoogleOutcome.network => http.ClientException(
    'Simulated network failure (debug)',
  ),
  GoogleOutcome.serverError => const AuthException(
    'Simulated server error (debug)',
  ),
};

/// Auth datasource whose Google sign-in can end in a chosen failure. It
/// throws the same exceptions the real flow raises, so the production
/// failure mapping and the screens run unchanged. Success cannot be
/// simulated: it needs a real Google token.
class SimulatedAuthDatasource extends SupabaseAuthDatasource {
  SimulatedAuthDatasource(this.controller);

  final DebugSimulationController controller;

  /// The simulated account's user id, or null when the real session is used.
  String? get simulatedUserId => testPersonaUserId(controller.value);

  /// Profile shown for a test account or a test listing owner.
  static UserModel testProfile(String id) =>
      UserModel(uid: id, name: testProfileName(id), email: '$id@test.invalid');

  // A simulated account is always signed in, verified and with a profile, so
  // the router and the guards let it through.
  @override
  String? get currentUserId => simulatedUserId ?? super.currentUserId;

  @override
  bool get isAuthenticated => simulatedUserId != null || super.isAuthenticated;

  @override
  Future<bool> isEmailVerified() async =>
      simulatedUserId != null || await super.isEmailVerified();

  @override
  Stream<bool> watchEmailVerificationStatus() => simulatedUserId != null
      ? Stream<bool>.value(true)
      : super.watchEmailVerificationStatus();

  @override
  Future<bool> checkHasProfile() async =>
      simulatedUserId != null || await super.checkHasProfile();

  @override
  Stream<UserModel> getProfileStream({String? id}) {
    final target = id ?? simulatedUserId;
    if (isTestId(target)) return Stream<UserModel>.value(testProfile(target!));
    return super.getProfileStream(id: id);
  }

  /// Logging out of a simulated account returns to the real session.
  @override
  Future<void> logOut() async {
    if (simulatedUserId == null) return super.logOut();
    controller.update(controller.value.copyWith(persona: TestPersona.real));
  }

  @override
  Future<void> signInWithGoogle() async {
    final error = simulatedGoogleErrorFor(controller.value.googleOutcome);
    if (error == null) return super.signInWithGoogle();
    throw error;
  }
}
