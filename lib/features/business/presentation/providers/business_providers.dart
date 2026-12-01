import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ournego/core/geocoding/geocoding_providers.dart';
import 'package:ournego/features/auth/presentation/providers/auth_providers.dart';
import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/data/datasources/business_confirmation_supabase_datasource.dart';
import 'package:ournego/features/business/data/datasources/business_report_supabase_datasource.dart';
import 'package:ournego/features/business/data/datasources/business_supabase_datasource.dart';
import 'package:ournego/features/business/data/datasources/business_trust_supabase_datasource.dart';
import 'package:ournego/features/business/data/repositories/business_confirmation_repository_impl.dart';
import 'package:ournego/features/business/data/repositories/business_report_repository_impl.dart';
import 'package:ournego/features/business/data/repositories/business_repository_impl.dart';
import 'package:ournego/features/business/data/repositories/business_trust_repository_impl.dart';
import 'package:ournego/features/business/domain/entities/business_confirmation_answer.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/domain/entities/business_panel_metrics.dart';
import 'package:ournego/features/business/domain/repositories/business_confirmation_repository.dart';
import 'package:ournego/features/business/domain/repositories/business_report_repository.dart';
import 'package:ournego/features/business/domain/repositories/business_repository.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';
import 'package:ournego/features/business/domain/usecases/check_if_owner_usecase.dart';
import 'package:ournego/features/business/domain/usecases/delete_business_image_usecase.dart';
import 'package:ournego/features/business/domain/usecases/delete_business_phone_number_usecase.dart';
import 'package:ournego/features/business/domain/usecases/get_addresses_suggestions_usecase.dart';
import 'package:ournego/features/business/domain/usecases/appeal_business_review_usecase.dart';
import 'package:ournego/features/business/domain/usecases/get_business_open_report_summary_usecase.dart';
import 'package:ournego/features/business/domain/usecases/get_business_verification_progress_usecase.dart';
import 'package:ournego/features/business/domain/usecases/get_my_business_confirmation_usecase.dart';
import 'package:ournego/features/business/domain/usecases/get_owned_business_usecase.dart';
import 'package:ournego/features/business/domain/usecases/reorder_business_images_usecase.dart';
import 'package:ournego/features/business/domain/usecases/watch_owned_business_review_state_usecase.dart';
import 'package:ournego/features/business/domain/usecases/get_business_panel_metrics_usecase.dart';
import 'package:ournego/features/business/domain/usecases/insert_business_image_usecase.dart';
import 'package:ournego/features/business/domain/usecases/register_business_usecase.dart';
import 'package:ournego/features/business/domain/usecases/submit_business_confirmation_usecase.dart';
import 'package:ournego/features/business/domain/usecases/submit_business_report_usecase.dart';
import 'package:ournego/features/business/domain/usecases/submit_business_for_review_usecase.dart';
import 'package:ournego/features/business/domain/usecases/upsert_business_category_usecase.dart';
import 'package:ournego/features/business/domain/usecases/upsert_business_description_usecase.dart';
import 'package:ournego/features/business/domain/usecases/upsert_business_hours_usecase.dart';
import 'package:ournego/features/business/domain/usecases/upsert_business_location_usecase.dart';
import 'package:ournego/features/business/domain/usecases/upsert_business_name_usecase.dart';
import 'package:ournego/features/business/domain/usecases/upsert_business_phone_number_usecase.dart';

// |---------------------------------| \\
// |------- LAYER 1: DATASOURCES ---| \\
// |---------------------------------| \\

final businessSupabaseDatasourceProvider = Provider<BusinessSupabaseDatasource>(
  (ref) => BusinessSupabaseDatasource(),
);

final businessConfirmationDatasourceProvider =
    Provider<BusinessConfirmationSupabaseDatasource>(
      (ref) => BusinessConfirmationSupabaseDatasource(),
    );

final businessTrustDatasourceProvider =
    Provider<BusinessTrustSupabaseDatasource>(
      (ref) => BusinessTrustSupabaseDatasource(),
    );

final businessReportDatasourceProvider =
    Provider<BusinessReportSupabaseDatasource>(
      (ref) => BusinessReportSupabaseDatasource(),
    );

// |---------------------------------| \\
// |------- LAYER 2: REPOSITORIES --| \\
// |---------------------------------| \\

final businessRepositoryProvider = Provider<BusinessRepository>((ref) {
  final businessDatasource = ref.watch(businessSupabaseDatasourceProvider);
  final geocodingDatasource = ref.watch(locationIqGeocodingDatasourceProvider);
  return BusinessRepositoryImpl(
    businessDatasource: businessDatasource,
    geocodingDatasource: geocodingDatasource,
  );
});

final businessConfirmationRepositoryProvider =
    Provider<BusinessConfirmationRepository>((ref) {
      final datasource = ref.watch(businessConfirmationDatasourceProvider);
      return BusinessConfirmationRepositoryImpl(datasource: datasource);
    });

final businessTrustRepositoryProvider = Provider<BusinessTrustRepository>((
  ref,
) {
  final datasource = ref.watch(businessTrustDatasourceProvider);
  return BusinessTrustRepositoryImpl(datasource: datasource);
});

final businessReportRepositoryProvider = Provider<BusinessReportRepository>((
  ref,
) {
  final datasource = ref.watch(businessReportDatasourceProvider);
  return BusinessReportRepositoryImpl(datasource: datasource);
});

// |---------------------------------| \\
// |------- LAYER 3: USECASES ------| \\
// |---------------------------------| \\

// NOTE: For auth state (isLoggedIn), use authSessionProvider from
// 'package:ournego/features/auth/presentation/providers/auth_providers.dart'

final getAdressesSuggestionsUsecaseProvider =
    Provider<GetAddressesSuggestionsUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return GetAddressesSuggestionsUsecase(repository: repository);
    });

final registerBusinessUsecaseProvider = Provider<RegisterBusinessUsecase>((
  ref,
) {
  final repository = ref.watch(businessRepositoryProvider);
  return RegisterBusinessUsecase(repository: repository);
});

final submitBusinessForReviewUsecaseProvider =
    Provider<SubmitBusinessForReviewUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return SubmitBusinessForReviewUsecase(repository: repository);
    });

final upsertBusinessNameUsecaseProvider = Provider<UpsertBusinessNameUsecase>((
  ref,
) {
  final repository = ref.watch(businessRepositoryProvider);
  return UpsertBusinessNameUsecase(repository: repository);
});

final upsertBusinessDescriptionUsecaseProvider =
    Provider<UpsertBusinessDescriptionUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return UpsertBusinessDescriptionUsecase(repository: repository);
    });

final upsertBusinessLocationUsecaseProvider =
    Provider<UpsertBusinessLocationUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return UpsertBusinessLocationUsecase(repository: repository);
    });

final upsertBusinessCategoryUsecaseProvider =
    Provider<UpsertBusinessCategoryUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return UpsertBusinessCategoryUsecase(repository: repository);
    });

final insertBusinessImageUsecaseProvider = Provider<InsertBusinessImageUsecase>(
  (ref) {
    final repository = ref.watch(businessRepositoryProvider);
    return InsertBusinessImageUsecase(repository: repository);
  },
);

final reorderBusinessImagesUsecaseProvider =
    Provider<ReorderBusinessImagesUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return ReorderBusinessImagesUsecase(repository: repository);
    });

final deleteBusinessImageUsecaseProvider = Provider<DeleteBusinessImageUsecase>(
  (ref) {
    final repository = ref.watch(businessRepositoryProvider);
    return DeleteBusinessImageUsecase(repository: repository);
  },
);

final upsertBusinessPhoneNumberUsecaseProvider =
    Provider<UpsertBusinessPhoneNumberUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return UpsertBusinessPhoneNumberUsecase(repository: repository);
    });

final upsertBusinessHoursUsecaseProvider = Provider<UpsertBusinessHoursUsecase>(
  (ref) {
    final repository = ref.watch(businessRepositoryProvider);
    return UpsertBusinessHoursUsecase(repository: repository);
  },
);

final deleteBusinessPhoneNumberUsecaseProvider =
    Provider<DeleteBusinessPhoneNumberUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return DeleteBusinessPhoneNumberUsecase(repository: repository);
    });

final checkIfOwnerUsecaseProvider = Provider<CheckIfOwnerUsecase>((ref) {
  final repository = ref.watch(businessRepositoryProvider);
  return CheckIfOwnerUsecase(repository: repository);
});

final watchOwnedBusinessReviewStateUsecaseProvider =
    Provider<WatchOwnedBusinessReviewStateUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return WatchOwnedBusinessReviewStateUsecase(repository: repository);
    });

final getOwnedBusinessUsecaseProvider = Provider<GetOwnedBusinessUsecase>((
  ref,
) {
  final repository = ref.watch(businessRepositoryProvider);
  return GetOwnedBusinessUsecase(repository: repository);
});

final getBusinessPanelMetricsUsecaseProvider =
    Provider<GetBusinessPanelMetricsUsecase>((ref) {
      final repository = ref.watch(businessRepositoryProvider);
      return GetBusinessPanelMetricsUsecase(repository: repository);
    });

final getMyBusinessConfirmationUsecaseProvider =
    Provider<GetMyBusinessConfirmationUsecase>((ref) {
      final repository = ref.watch(businessConfirmationRepositoryProvider);
      return GetMyBusinessConfirmationUsecase(repository: repository);
    });

final submitBusinessConfirmationUsecaseProvider =
    Provider<SubmitBusinessConfirmationUsecase>((ref) {
      final repository = ref.watch(businessConfirmationRepositoryProvider);
      return SubmitBusinessConfirmationUsecase(repository: repository);
    });

final appealBusinessReviewUsecaseProvider =
    Provider<AppealBusinessReviewUsecase>((ref) {
      final repository = ref.watch(businessTrustRepositoryProvider);
      return AppealBusinessReviewUsecase(repository: repository);
    });

final getBusinessOpenReportSummaryUsecaseProvider =
    Provider<GetBusinessOpenReportSummaryUsecase>((ref) {
      final repository = ref.watch(businessTrustRepositoryProvider);
      return GetBusinessOpenReportSummaryUsecase(repository: repository);
    });

final getBusinessVerificationProgressUsecaseProvider =
    Provider<GetBusinessVerificationProgressUsecase>((ref) {
      final repository = ref.watch(businessTrustRepositoryProvider);
      return GetBusinessVerificationProgressUsecase(repository: repository);
    });

final submitBusinessReportUsecaseProvider =
    Provider<SubmitBusinessReportUsecase>((ref) {
      final repository = ref.watch(businessReportRepositoryProvider);
      return SubmitBusinessReportUsecase(repository: repository);
    });

final isOwnerProvider = FutureProvider<bool>((ref) async {
  // Watching the user id re-runs the check on every login/logout, so a stale
  // value from a previous (or anonymous) session is never reused.
  ref.watch(currentUserIdProvider);
  final usecase = ref.watch(checkIfOwnerUsecaseProvider);
  final result = await usecase();
  // Failures must surface: treating them as "not owner" shows the wrong screen.
  return result.fold((failure) => throw failure, (isOwner) => isOwner);
});

final ownedBusinessProvider = FutureProvider<OwnedBusinessProfile?>((
  ref,
) async {
  // Same as [isOwnerProvider]: refetch when the signed-in user changes.
  ref.watch(currentUserIdProvider);
  final usecase = ref.watch(getOwnedBusinessUsecaseProvider);
  final result = await usecase();
  return result.fold((failure) => throw failure, (business) => business);
});

/// Realtime review state of the owner's listing. A change means the panel
/// should refetch [ownedBusinessProvider].
final ownedBusinessReviewStateProvider = StreamProvider<String?>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(watchOwnedBusinessReviewStateUsecaseProvider).call();
});

final businessPanelMetricsProvider =
    FutureProvider.family<BusinessPanelMetrics, String>((
      ref,
      businessId,
    ) async {
      final usecase = ref.watch(getBusinessPanelMetricsUsecaseProvider);
      final result = await usecase(businessId: businessId);
      return result.fold(
        (failure) => const BusinessPanelMetrics(
          averageRating: 0,
          monthlyInteractions: 0,
          favoriteCount: 0,
        ),
        (metrics) => metrics,
      );
    });

/// Aggregate verification progress of an owned listing. Refreshed whenever the
/// owned listing is refetched (its review state changes in realtime).
final businessVerificationProgressProvider =
    FutureProvider.family<BusinessVerificationProgress, String>((
      ref,
      businessId,
    ) async {
      ref.watch(ownedBusinessProvider);
      final result = await ref.read(
        getBusinessVerificationProgressUsecaseProvider,
      )(businessId: businessId);
      return result.fold((failure) => throw failure, (progress) => progress);
    });

/// Open reports of an owned listing by reason (counts only). Refreshed with the
/// owned listing.
final businessOpenReportSummaryProvider =
    FutureProvider.family<Map<BusinessReportReason, int>, String>((
      ref,
      businessId,
    ) async {
      ref.watch(ownedBusinessProvider);
      final result = await ref.read(
        getBusinessOpenReportSummaryUsecaseProvider,
      )(businessId: businessId);
      return result.fold((failure) => throw failure, (summary) => summary);
    });

/// The signed-in user's answer to "¿Conoces este negocio?" for one business.
///
/// `null` data means the user has not answered yet; the server row is the
/// source of truth, so nothing is cached locally. It watches the signed-in user,
/// so a different account never reuses another account's answer.
final businessConfirmationProvider =
    AsyncNotifierProvider.family<
      BusinessConfirmationNotifier,
      BusinessConfirmationAnswer?,
      String
    >(BusinessConfirmationNotifier.new);

class BusinessConfirmationNotifier
    extends AsyncNotifier<BusinessConfirmationAnswer?> {
  BusinessConfirmationNotifier(this.businessId);

  final String businessId;

  @override
  Future<BusinessConfirmationAnswer?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    final result = await ref.read(getMyBusinessConfirmationUsecaseProvider)(
      businessId: businessId,
    );
    return result.fold((failure) => throw failure, (answer) => answer);
  }

  /// Sends [answer]. Returns `null` on success or the [Failure] so the caller
  /// can keep the card visible and let the user try again.
  Future<Failure?> submit(BusinessConfirmationAnswer answer) async {
    final result = await ref.read(submitBusinessConfirmationUsecaseProvider)(
      businessId: businessId,
      answer: answer,
    );
    return result.fold(
      // The state is untouched on failure so the card stays and can retry.
      (failure) => failure,
      (stored) {
        state = AsyncData(stored);
        return null;
      },
    );
  }
}
