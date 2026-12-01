import 'dart:async';

import 'package:dartz/dartz.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_controller.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/data/repositories/business_confirmation_repository_impl.dart';
import 'package:ournego/features/business/data/repositories/business_report_repository_impl.dart';
import 'package:ournego/features/business/data/repositories/business_repository_impl.dart';
import 'package:ournego/features/business/data/repositories/business_trust_repository_impl.dart';
import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/business/domain/entities/business_confirmation_answer.dart';
import 'package:ournego/features/business/domain/entities/business_image_data.dart';
import 'package:ournego/features/business/domain/entities/business_panel_metrics.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/map/data/repositories/map_repository_impl.dart';
import 'package:ournego/features/map/domain/entities/business.dart';
import 'package:ournego/features/moderation/data/repositories/moderation_repository_impl.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/features/moderation/domain/entities/review_decision.dart';
import 'package:ournego/features/moderation/domain/entities/review_listing.dart';
import 'package:ournego/features/moderation/domain/entities/review_log_entry.dart';

/// What every test-world decorator needs: the simulation and the world.
class TestWorldContext {
  const TestWorldContext(this.controller, this.world);

  final DebugSimulationController controller;
  final TestWorld world;

  TestPersona get persona => controller.value.persona;

  /// Who acts in the world: the simulated account, or a stand-in for the real
  /// session (which is never sent to the server for test listings).
  String get accountId =>
      testPersonaUserId(controller.value) ?? testRealAccountId;

  /// Whether fake listings take part in lists (shown on the map or an
  /// account is simulated).
  bool get worldVisible =>
      controller.value.showTestBusinesses || persona.isSimulated;

  /// The test listing the owner account owns, if that account is selected.
  String? get ownedId =>
      persona == TestPersona.owner ? controller.value.ownerBusinessId : null;
}

/// Runs [real] and returns its value, or [fallback] when it fails. Used when a
/// simulated account has no real access (a fake reviewer is not on the real
/// allow-list), so the fake data still shows.
Future<T> _orFallback<T>(
  Future<Either<Failure, T>> Function() real,
  T fallback,
) async {
  final result = await real();
  return result.fold((_) => fallback, (value) => value);
}

class TestWorldMapRepository extends MapRepositoryImpl {
  TestWorldMapRepository({
    required super.geolocationDatasource,
    required super.businessesDatasource,
    required this.context,
  });

  final TestWorldContext context;

  TestWorld get _world => context.world;

  @override
  Stream<List<Business>> getBusinesses() {
    late final StreamController<List<Business>> out;
    StreamSubscription<List<Business>>? subscription;
    List<Business>? real;

    void emit() {
      final current = real;
      if (current == null || out.isClosed) return;
      out.add([
        ...current,
        if (context.controller.value.showTestBusinesses)
          ..._world.publicBusinesses(),
      ]);
    }

    out = StreamController<List<Business>>(
      onListen: () {
        subscription = super.getBusinesses().listen((list) {
          real = list;
          emit();
        }, onError: out.addError);
        _world.addListener(emit);
        context.controller.addListener(emit);
      },
      onCancel: () async {
        _world.removeListener(emit);
        context.controller.removeListener(emit);
        await subscription?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<Either<Failure, Business?>> getBusinessById(String businessId) async {
    if (!isTestId(businessId)) return super.getBusinessById(businessId);
    final b = _world.byId(businessId);
    return Right(b == null ? null : _world.toBusiness(b));
  }

  @override
  Future<Either<Failure, void>> addBusinessToFavorites(String businessId) {
    if (!isTestId(businessId)) return super.addBusinessToFavorites(businessId);
    _world.setFavorite(context.accountId, businessId, true);
    return Future.value(const Right(null));
  }

  @override
  Future<Either<Failure, void>> removeBusinessFromFavorites(String businessId) {
    if (!isTestId(businessId)) {
      return super.removeBusinessFromFavorites(businessId);
    }
    _world.setFavorite(context.accountId, businessId, false);
    return Future.value(const Right(null));
  }

  @override
  Stream<bool> isBusinessFavorite(String businessId) {
    if (!isTestId(businessId)) return super.isBusinessFavorite(businessId);
    return Stream<bool>.multi((controller) {
      void emit() =>
          controller.add(_world.isFavorite(context.accountId, businessId));
      emit();
      _world.addListener(emit);
      controller.onCancel = () => _world.removeListener(emit);
    });
  }

  @override
  Future<Either<Failure, void>> trackBusinessVisit({
    required String businessId,
    required String source,
  }) {
    if (!isTestId(businessId)) {
      return super.trackBusinessVisit(businessId: businessId, source: source);
    }
    return Future.value(const Right(null));
  }
}

class TestWorldBusinessRepository extends BusinessRepositoryImpl {
  TestWorldBusinessRepository({
    required super.businessDatasource,
    required super.geocodingDatasource,
    required this.context,
  });

  final TestWorldContext context;

  @override
  Future<Either<Failure, bool>> checkIfOwner() async {
    if (context.persona.isSimulated) return Right(context.ownedId != null);
    return super.checkIfOwner();
  }

  @override
  Future<Either<Failure, OwnedBusinessProfile?>> getOwnedBusiness() async {
    if (!context.persona.isSimulated) return super.getOwnedBusiness();
    final id = context.ownedId;
    return Right(id == null ? null : context.world.owned(id));
  }

  /// Emits a new value on every world change so the owner panel refetches.
  @override
  Stream<String?> watchOwnedBusinessReviewState() {
    final id = context.ownedId;
    if (!context.persona.isSimulated) {
      return super.watchOwnedBusinessReviewState();
    }
    if (id == null) return Stream<String?>.value(null);
    return Stream<String?>.multi((controller) {
      void emit() {
        final b = context.world.byId(id);
        controller.add(
          b == null ? null : '${b.status.wire}#${context.world.revision}',
        );
      }

      emit();
      context.world.addListener(emit);
      controller.onCancel = () => context.world.removeListener(emit);
    });
  }

  // --- Owner edits of a test listing happen in memory --------------------

  Future<Either<Failure, void>> _local(
    String businessId,
    Future<Either<Failure, void>> Function() real,
    void Function(TestWorld world) change,
  ) {
    if (!isTestId(businessId)) return real();
    change(context.world);
    return Future.value(const Right(null));
  }

  @override
  Future<Either<Failure, void>> upsertBusinessName({
    required String businessId,
    required String name,
  }) => _local(
    businessId,
    () => super.upsertBusinessName(businessId: businessId, name: name),
    (w) => w.editName(businessId, name),
  );

  @override
  Future<Either<Failure, void>> upsertBusinessDescription({
    required String businessId,
    required String description,
  }) => _local(
    businessId,
    () => super.upsertBusinessDescription(
      businessId: businessId,
      description: description,
    ),
    (w) => w.editDescription(businessId, description),
  );

  @override
  Future<Either<Failure, void>> upsertBusinessLocation({
    required String businessId,
    required String address,
    required double latitude,
    required double longitude,
  }) => _local(
    businessId,
    () => super.upsertBusinessLocation(
      businessId: businessId,
      address: address,
      latitude: latitude,
      longitude: longitude,
    ),
    (w) => w.editLocation(businessId, address, latitude, longitude),
  );

  @override
  Future<Either<Failure, void>> upsertBusinessCategory({
    required String businessId,
    required int category,
  }) => _local(
    businessId,
    () => super.upsertBusinessCategory(
      businessId: businessId,
      category: category,
    ),
    (w) => w.editCategory(businessId, category),
  );

  @override
  Future<Either<Failure, void>> insertBusinessImage({
    required String businessId,
    required BusinessImageData image,
  }) => _local(
    businessId,
    () => super.insertBusinessImage(businessId: businessId, image: image),
    (w) => w.addImage(businessId, image.bytes),
  );

  @override
  Future<Either<Failure, void>> reorderBusinessImages({
    required String businessId,
    required List<String> imageUrls,
  }) => _local(
    businessId,
    () => super.reorderBusinessImages(
      businessId: businessId,
      imageUrls: imageUrls,
    ),
    (w) => w.reorderImages(businessId, imageUrls),
  );

  @override
  Future<Either<Failure, void>> deleteBusinessImage({
    required String businessId,
    required String imageUrl,
  }) => _local(
    businessId,
    () => super.deleteBusinessImage(businessId: businessId, imageUrl: imageUrl),
    (w) => w.deleteImage(businessId, imageUrl),
  );

  @override
  Future<Either<Failure, void>> upsertBusinessPhoneNumber({
    required String businessId,
    required String phoneNumber,
  }) => _local(
    businessId,
    () => super.upsertBusinessPhoneNumber(
      businessId: businessId,
      phoneNumber: phoneNumber,
    ),
    (w) => w.editPhone(businessId, phoneNumber),
  );

  @override
  Future<Either<Failure, void>> deleteBusinessPhoneNumber({
    required String businessId,
  }) => _local(
    businessId,
    () => super.deleteBusinessPhoneNumber(businessId: businessId),
    (w) => w.editPhone(businessId, null),
  );

  @override
  Future<Either<Failure, void>> upsertBusinessHours({
    required String businessId,
    required List<AppSchedule> hours,
  }) => _local(
    businessId,
    () => super.upsertBusinessHours(businessId: businessId, hours: hours),
    (w) => w.editHours(businessId, hours),
  );

  @override
  Future<Either<Failure, void>> submitBusinessForReview({
    required String businessId,
  }) async {
    if (!isTestId(businessId)) {
      return super.submitBusinessForReview(businessId: businessId);
    }
    return context.world.submitForReview(businessId)
        ? const Right(null)
        : Left(BusinessRegistrationValidationFailure());
  }

  @override
  Future<Either<Failure, BusinessPanelMetrics>> getBusinessPanelMetrics({
    required String businessId,
  }) async {
    if (!isTestId(businessId)) {
      return super.getBusinessPanelMetrics(businessId: businessId);
    }
    return Right(
      BusinessPanelMetrics(
        averageRating: 4.5,
        monthlyInteractions: 12,
        favoriteCount: context.world.favoriteCount(businessId),
      ),
    );
  }
}

class TestWorldConfirmationRepository
    extends BusinessConfirmationRepositoryImpl {
  TestWorldConfirmationRepository({
    required super.datasource,
    required this.context,
  });

  final TestWorldContext context;

  @override
  Future<Either<Failure, BusinessConfirmationAnswer?>> getMyAnswer({
    required String businessId,
  }) async {
    if (!isTestId(businessId)) return super.getMyAnswer(businessId: businessId);
    return Right(context.world.myAnswer(context.accountId, businessId));
  }

  @override
  Future<Either<Failure, BusinessConfirmationAnswer>> submitAnswer({
    required String businessId,
    required BusinessConfirmationAnswer answer,
  }) async {
    if (!isTestId(businessId)) {
      return super.submitAnswer(businessId: businessId, answer: answer);
    }
    return Right(
      context.world.submitAnswer(context.accountId, businessId, answer),
    );
  }
}

class TestWorldReportRepository extends BusinessReportRepositoryImpl {
  TestWorldReportRepository({required super.datasource, required this.context});

  final TestWorldContext context;

  @override
  Future<Either<Failure, Unit>> submitReport({
    required String businessId,
    required BusinessReportReason reason,
    String? note,
  }) async {
    if (!isTestId(businessId)) {
      return super.submitReport(
        businessId: businessId,
        reason: reason,
        note: note,
      );
    }
    context.world.submitReport(context.accountId, businessId, reason, note);
    return const Right(unit);
  }
}

class TestWorldTrustRepository extends BusinessTrustRepositoryImpl {
  TestWorldTrustRepository({required super.datasource, required this.context});

  final TestWorldContext context;

  @override
  Future<Either<Failure, BusinessVerificationProgress>>
  getVerificationProgress({required String businessId}) async {
    if (!isTestId(businessId)) {
      return super.getVerificationProgress(businessId: businessId);
    }
    return Right(context.world.progress(businessId));
  }

  @override
  Future<Either<Failure, Unit>> appealReview({
    required String businessId,
  }) async {
    if (!isTestId(businessId)) {
      return super.appealReview(businessId: businessId);
    }
    context.world.appeal(businessId);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Map<BusinessReportReason, int>>> getOpenReportSummary({
    required String businessId,
  }) async {
    if (!isTestId(businessId)) {
      return super.getOpenReportSummary(businessId: businessId);
    }
    return Right(context.world.openReportSummary(businessId));
  }
}

class TestWorldModerationRepository extends ModerationRepositoryImpl {
  TestWorldModerationRepository({
    required super.datasource,
    required this.context,
  });

  final TestWorldContext context;

  TestWorld get _world => context.world;

  @override
  Future<Either<Failure, bool>> isReviewer() async {
    if (context.persona.isSimulated) {
      return Right(context.persona == TestPersona.reviewer);
    }
    return super.isReviewer();
  }

  @override
  Future<Either<Failure, List<ReviewListing>>> getListings({
    required BusinessReviewStatus status,
  }) async {
    if (!context.worldVisible) return super.getListings(status: status);
    final real = context.persona.isSimulated
        ? <ReviewListing>[]
        : await _orFallback(
            () => super.getListings(status: status),
            <ReviewListing>[],
          );
    return Right([..._world.listings(status), ...real]);
  }

  @override
  Future<Either<Failure, List<ReviewLogEntry>>> getReviewLog({
    required String businessId,
  }) async {
    if (!isTestId(businessId)) {
      return super.getReviewLog(businessId: businessId);
    }
    return Right(_world.byId(businessId)?.log ?? const []);
  }

  @override
  Future<Either<Failure, void>> decide({
    required String businessId,
    required ReviewDecision decision,
    String? reason,
  }) async {
    if (!isTestId(businessId)) {
      return super.decide(
        businessId: businessId,
        decision: decision,
        reason: reason,
      );
    }
    if (decision.requiresReason && (reason?.trim().isEmpty ?? true)) {
      return Left(ModerationReasonRequiredFailure());
    }
    return _world.decide(context.accountId, businessId, decision, reason)
        ? const Right(null)
        : Left(ModerationStaleFailure());
  }

  @override
  Future<Either<Failure, List<ReportCase>>> getReportCases() async {
    if (!context.worldVisible) return super.getReportCases();
    final real = context.persona.isSimulated
        ? <ReportCase>[]
        : await _orFallback(() => super.getReportCases(), <ReportCase>[]);
    return Right([..._world.reportCases(), ...real]);
  }

  @override
  Future<Either<Failure, void>> resolveAbuseFlag({
    required int flagId,
    required bool release,
  }) async {
    if (flagId < firstFlagId) {
      return super.resolveAbuseFlag(flagId: flagId, release: release);
    }
    _world.resolveFlag(context.accountId, flagId, release: release);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> resolveReportCase({
    required String businessId,
    required ReportCaseDecision decision,
    String? reason,
  }) async {
    if (!isTestId(businessId)) {
      return super.resolveReportCase(
        businessId: businessId,
        decision: decision,
        reason: reason,
      );
    }
    if (decision == ReportCaseDecision.uphold &&
        (reason?.trim().isEmpty ?? true)) {
      return Left(ModerationReasonRequiredFailure());
    }
    _world.resolveReports(context.accountId, businessId, decision, reason);
    return const Right(null);
  }
}
