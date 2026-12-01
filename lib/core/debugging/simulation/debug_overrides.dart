import 'package:flutter_riverpod/flutter_riverpod.dart' show Ref;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation_controller.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/debugging/simulation/simulated_auth_datasource.dart';
import 'package:ournego/core/debugging/simulation/simulated_location_datasource.dart';
import 'package:ournego/core/debugging/simulation/simulated_connectivity.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_image_server.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world_repositories.dart';
import 'package:ournego/core/geocoding/geocoding_providers.dart';
import 'package:ournego/core/geocoding/locationiq_geocoding_datasource.dart';
import 'package:ournego/core/location/geolocator_location_datasource.dart';
import 'package:ournego/core/network/connectivity_providers.dart';
import 'package:ournego/features/auth/presentation/providers/auth_providers.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/moderation/presentation/providers/moderation_providers.dart';
import 'package:ournego/features/map/presentation/providers/map_providers.dart';

/// Provider overrides that route the app through the simulator. Debug only.
List<Override> debugSimulationOverrides(
  DebugSimulationController controller,
  http.Client httpClient,
  TestImageServer testImages,
) {
  TestWorldContext contextOf(Ref ref) =>
      TestWorldContext(controller, ref.watch(testWorldProvider));
  return [
    debugSimulationControllerProvider.overrideWithValue(controller),
    testImageServerProvider.overrideWithValue(testImages),
    connectivityStatusProvider.overrideWith(
      (ref) => simulatedConnectivityStream(ref),
    ),
    geolocationDatasourceProvider.overrideWith(
      (ref) => SimulatedLocationDatasource(
        controller: controller,
        real: GeolocatorLocationDatasource(),
      ),
    ),
    supabaseAuthDatasourceProvider.overrideWith(
      (ref) => SimulatedAuthDatasource(controller),
    ),
    locationIqGeocodingDatasourceProvider.overrideWith(
      (ref) => LocationIqGeocodingDatasource(client: httpClient),
    ),

    // Test accounts: a simulated account is signed in as far as the app can tell.
    authSessionStatusProvider.overrideWith((ref) {
      final simulation = ref.watch(debugSimulationValueProvider);
      if (testPersonaUserId(simulation) != null) return true;
      return ref.watch(authSessionProvider).value ??
          Supabase.instance.client.auth.currentUser != null;
    }),
    currentUserIdProvider.overrideWith((ref) {
      final simulatedId = testPersonaUserId(
        ref.watch(debugSimulationValueProvider),
      );
      if (simulatedId != null) return simulatedId;
      if (!ref.watch(authSessionStatusProvider)) return null;
      return Supabase.instance.client.auth.currentUser?.id;
    }),
    mapRepositoryProvider.overrideWith(
      (ref) => TestWorldMapRepository(
        geolocationDatasource: ref.watch(geolocationDatasourceProvider),
        businessesDatasource: ref.watch(businessesDatasourceProvider),
        context: contextOf(ref),
      ),
    ),
    businessRepositoryProvider.overrideWith(
      (ref) => TestWorldBusinessRepository(
        businessDatasource: ref.watch(businessSupabaseDatasourceProvider),
        geocodingDatasource: ref.watch(locationIqGeocodingDatasourceProvider),
        context: contextOf(ref),
      ),
    ),
    businessConfirmationRepositoryProvider.overrideWith(
      (ref) => TestWorldConfirmationRepository(
        datasource: ref.watch(businessConfirmationDatasourceProvider),
        context: contextOf(ref),
      ),
    ),
    businessReportRepositoryProvider.overrideWith(
      (ref) => TestWorldReportRepository(
        datasource: ref.watch(businessReportDatasourceProvider),
        context: contextOf(ref),
      ),
    ),
    businessTrustRepositoryProvider.overrideWith(
      (ref) => TestWorldTrustRepository(
        datasource: ref.watch(businessTrustDatasourceProvider),
        context: contextOf(ref),
      ),
    ),
    moderationRepositoryProvider.overrideWith(
      (ref) => TestWorldModerationRepository(
        datasource: ref.watch(moderationDatasourceProvider),
        context: contextOf(ref),
      ),
    ),
  ];
}
