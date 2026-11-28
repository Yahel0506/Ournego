import 'package:dartz/dartz.dart';
import 'package:ournego/core/location/app_position.dart';
import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/business/domain/entities/business_image_data.dart';
import 'package:ournego/features/business/domain/entities/business_panel_metrics.dart';
import 'package:ournego/features/business/domain/entities/business_submission_result.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';

import '../../../../core/failures.dart';

abstract class BusinessRepository {
  Future<Either<Failure, List<AppPosition>>> getAddressesSuggestions(
    String query,
  );

  Future<Either<Failure, BusinessSubmissionResult>> registerBusiness({
    required String businessId,
    required String name,
    required String description,
    required int category,
    required String address,
    required double latitude,
    required double longitude,
    required BusinessImageData image,
    required String phoneNumber,
    required List<AppSchedule> hours,
  });

  Future<Either<Failure, bool>> checkIfOwner();

  Future<Either<Failure, OwnedBusinessProfile?>> getOwnedBusiness();

  /// Emits a new value whenever the review state of the owner's listing
  /// changes on the server (null when there is no listing).
  Stream<String?> watchOwnedBusinessReviewState();

  /// Asks for a (new) review of a `rejected` or `withdrawn` listing, moving it
  /// to `pending`. Fails with [BusinessRegistrationValidationFailure] when the
  /// listing is in any other state. Never publishes: only a reviewer approves.
  Future<Either<Failure, void>> submitBusinessForReview({
    required String businessId,
  });

  Future<Either<Failure, void>> upsertBusinessName({
    required String businessId,
    required String name,
  });

  Future<Either<Failure, void>> upsertBusinessDescription({
    required String businessId,
    required String description,
  });

  Future<Either<Failure, void>> upsertBusinessLocation({
    required String businessId,
    required String address,
    required double latitude,
    required double longitude,
  });

  Future<Either<Failure, void>> upsertBusinessCategory({
    required String businessId,
    required int category,
  });

  Future<Either<Failure, void>> insertBusinessImage({
    required String businessId,
    required BusinessImageData image,
  });

  /// Saves the photo order; the first photo is the main one.
  Future<Either<Failure, void>> reorderBusinessImages({
    required String businessId,
    required List<String> imageUrls,
  });

  Future<Either<Failure, void>> deleteBusinessImage({
    required String businessId,
    required String imageUrl,
  });

  Future<Either<Failure, void>> upsertBusinessPhoneNumber({
    required String businessId,
    required String phoneNumber,
  });

  Future<Either<Failure, void>> deleteBusinessPhoneNumber({
    required String businessId,
  });

  Future<Either<Failure, void>> upsertBusinessHours({
    required String businessId,
    required List<AppSchedule> hours,
  });

  Future<Either<Failure, BusinessPanelMetrics>> getBusinessPanelMetrics({
    required String businessId,
  });
}
