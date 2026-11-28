import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ournego/core/geocoding/geocoding_providers.dart';
import 'package:ournego/core/location/geolocator_location_datasource.dart';
import 'package:ournego/core/location/location_datasource.dart';
import 'package:ournego/features/auth/domain/entities/app_user.dart';
import 'package:ournego/features/auth/domain/usecases/get_profile_usecase.dart';
import 'package:ournego/features/auth/presentation/providers/auth_providers.dart';
import 'package:ournego/features/map/data/datasources/local_manual_zone_datasource.dart';
import 'package:ournego/features/map/data/datasources/supabase_map_datasource.dart';
import 'package:ournego/features/map/data/repositories/manual_zone_repository_impl.dart';
import 'package:ournego/features/map/data/repositories/map_repository_impl.dart';
import 'package:ournego/features/map/domain/entities/business.dart';
import 'package:ournego/features/map/domain/entities/map_location_state.dart';
import 'package:ournego/features/map/domain/repositories/manual_zone_repository.dart';
import 'package:ournego/features/map/domain/repositories/map_repository.dart';
import 'package:ournego/features/map/domain/usecases/business_favorites_usecase.dart';
import 'package:ournego/features/map/domain/usecases/get_business_by_id_usecase.dart';
import 'package:ournego/features/map/domain/usecases/get_businesses_usecase.dart';
import 'package:ournego/features/map/domain/usecases/check_location_access_usecase.dart';
import 'package:ournego/features/map/domain/usecases/clear_manual_zone_usecase.dart';
import 'package:ournego/features/map/domain/usecases/enable_location_service_usecase.dart';
import 'package:ournego/features/map/domain/usecases/get_current_location_usecase.dart';
import 'package:ournego/features/map/domain/usecases/get_manual_zone_usecase.dart';
import 'package:ournego/features/map/domain/usecases/resolve_zone_from_point_usecase.dart';
import 'package:ournego/features/map/domain/usecases/save_manual_zone_usecase.dart';
import 'package:ournego/features/map/domain/usecases/search_zone_suggestions_usecase.dart';
import 'package:ournego/features/map/domain/usecases/request_location_permission_usecase.dart';
import 'package:ournego/features/map/domain/usecases/watch_location_service_usecase.dart';
import 'package:ournego/features/map/domain/usecases/track_business_visit_usecase.dart';
import 'package:ournego/features/map/presentation/providers/notifiers/map_businesses_notifier.dart';
import 'package:ournego/features/map/presentation/providers/notifiers/map_notifier.dart';
import 'package:ournego/features/map/presentation/providers/notifiers/map_voice_search_notifier.dart';
import 'package:ournego/features/map/presentation/services/speech_to_text_voice_search_service.dart';

// |---------------------------------| \\
// |------- LAYER 1: DATASOURCES ----| \\
// |---------------------------------| \\

final geolocationDatasourceProvider = Provider<LocationDatasource>(
  (ref) => GeolocatorLocationDatasource(),
);

final localManualZoneDatasourceProvider = Provider<LocalManualZoneDatasource>(
  (ref) => LocalManualZoneDatasource(),
);

final businessesDatasourceProvider = Provider<SupabaseMapDatasource>(
  (ref) => SupabaseMapDatasource(),
);

// |---------------------------------| \\
// |------- LAYER 2: REPOSITORY -----| \\
// |---------------------------------| \\

final mapRepositoryProvider = Provider<MapRepository>((ref) {
  final businessesDatasource = ref.watch(businessesDatasourceProvider);
  final geolocationDatasource = ref.watch(geolocationDatasourceProvider);
  return MapRepositoryImpl(
    geolocationDatasource: geolocationDatasource,
    businessesDatasource: businessesDatasource,
  );
});

final manualZoneRepositoryProvider = Provider<ManualZoneRepository>((ref) {
  return ManualZoneRepositoryImpl(
    geocodingDatasource: ref.watch(locationIqGeocodingDatasourceProvider),
    localDatasource: ref.watch(localManualZoneDatasourceProvider),
  );
});

// |---------------------------------| \\
// |------- LAYER 3: USECASES -------| \\
// |---------------------------------| \\

final getCurrentLocationUsecaseProvider = Provider<GetCurrentLocationUsecase>((
  ref,
) {
  final repository = ref.watch(mapRepositoryProvider);
  return GetCurrentLocationUsecase(repository: repository);
});

final checkLocationAccessUsecaseProvider = Provider<CheckLocationAccessUsecase>(
  (ref) {
    final repository = ref.watch(mapRepositoryProvider);
    return CheckLocationAccessUsecase(repository: repository);
  },
);

final requestLocationPermissionUsecaseProvider =
    Provider<RequestLocationPermissionUsecase>((ref) {
      final repository = ref.watch(mapRepositoryProvider);
      return RequestLocationPermissionUsecase(repository: repository);
    });

final enableLocationServiceUsecaseProvider =
    Provider<EnableLocationServiceUsecase>((ref) {
      final repository = ref.watch(mapRepositoryProvider);
      return EnableLocationServiceUsecase(repository: repository);
    });

final watchLocationServiceUsecaseProvider =
    Provider<WatchLocationServiceUsecase>((ref) {
      final repository = ref.watch(mapRepositoryProvider);
      return WatchLocationServiceUsecase(repository: repository);
    });

final searchZoneSuggestionsUsecaseProvider =
    Provider<SearchZoneSuggestionsUsecase>((ref) {
      final repository = ref.watch(manualZoneRepositoryProvider);
      return SearchZoneSuggestionsUsecase(repository: repository);
    });

final resolveZoneFromPointUsecaseProvider =
    Provider<ResolveZoneFromPointUsecase>((ref) {
      final repository = ref.watch(manualZoneRepositoryProvider);
      return ResolveZoneFromPointUsecase(repository: repository);
    });

final getManualZoneUsecaseProvider = Provider<GetManualZoneUsecase>((ref) {
  final repository = ref.watch(manualZoneRepositoryProvider);
  return GetManualZoneUsecase(repository: repository);
});

final saveManualZoneUsecaseProvider = Provider<SaveManualZoneUsecase>((ref) {
  final repository = ref.watch(manualZoneRepositoryProvider);
  return SaveManualZoneUsecase(repository: repository);
});

final clearManualZoneUsecaseProvider = Provider<ClearManualZoneUsecase>((ref) {
  final repository = ref.watch(manualZoneRepositoryProvider);
  return ClearManualZoneUsecase(repository: repository);
});

final getBusinessByIdUsecaseProvider = Provider<GetBusinessByIdUsecase>((ref) {
  final repository = ref.watch(mapRepositoryProvider);
  return GetBusinessByIdUsecase(repository: repository);
});

/// A business fetched ahead of time so the map can open its sheet without
/// waiting for the network (for example from the owner's panel). Read it with
/// `ref.exists` first: reading it triggers the fetch. Invalidate it when the
/// business changes.
final prefetchedBusinessProvider = FutureProvider.family<Business?, String>((
  ref,
  businessId,
) async {
  final usecase = ref.watch(getBusinessByIdUsecaseProvider);
  final result = await usecase(businessId);
  return result.fold((failure) => throw failure, (business) => business);
});

final businessFavoritesUsecaseProvider = Provider<BusinessFavoritesUsecase>((
  ref,
) {
  final repository = ref.watch(mapRepositoryProvider);
  return BusinessFavoritesUsecase(repository: repository);
});

final trackBusinessVisitUsecaseProvider = Provider<TrackBusinessVisitUsecase>((
  ref,
) {
  final repository = ref.watch(mapRepositoryProvider);
  return TrackBusinessVisitUsecase(repository: repository);
});

// |---------------------------------| \\
// |------- LAYER 4: STATE ----------| \\
// |---------------------------------| \\

final mapTilesEnabledProvider = Provider<bool>((ref) => true);

final mapProvider = AsyncNotifierProvider<MapNotifier, MapLocationState>(
  MapNotifier.new,
);

final businessesStreamProvider = StreamProvider<List<Business>>((ref) {
  final repository = ref.watch(mapRepositoryProvider);
  return GetBusinessesUsecase(repository: repository)();
});

/// Last businesses delivered, kept while the stream fails or reloads.
final mapBusinessesProvider =
    NotifierProvider<MapBusinessesNotifier, MapBusinesses>(
      MapBusinessesNotifier.new,
    );

final ownerProfileStreamProvider = StreamProvider.autoDispose
    .family<AppUser, String>((ref, ownerId) {
      final authRepository = ref.watch(authRepositoryProvider);
      return GetProfileUsecase(repository: authRepository)(userId: ownerId);
    });

final isBusinessFavoriteStreamProvider = StreamProvider.autoDispose
    .family<bool, String>((ref, businessId) {
      final repository = ref.watch(mapRepositoryProvider);
      return BusinessFavoritesUsecase(
        repository: repository,
      ).isFavorite(businessId);
    });

final mapVoiceSearchProvider =
    NotifierProvider<MapVoiceSearchNotifier, MapVoiceSearchState>(
      () => MapVoiceSearchNotifier(
        voiceSearchService: SpeechToTextVoiceSearchService(),
      ),
    );
