import 'package:dartz/dartz.dart';

import 'package:flutter/foundation.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/core/location/app_position.dart';
import 'package:ournego/core/geocoding/locationiq_geocoding_datasource.dart';
import 'package:ournego/core/network/network_error_classifier.dart';
import 'package:ournego/features/business/data/datasources/business_supabase_datasource.dart';
import 'package:ournego/features/business/data/errors/business_registration_exceptions.dart';
import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/business/domain/entities/business_image_data.dart';
import 'package:ournego/features/business/domain/entities/business_panel_metrics.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/business_submission_result.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/domain/repositories/business_repository.dart';

class BusinessRepositoryImpl implements BusinessRepository {
  final BusinessSupabaseDatasource businessDatasource;
  final LocationIqGeocodingDatasource geocodingDatasource;

  BusinessRepositoryImpl({
    required this.businessDatasource,
    required this.geocodingDatasource,
  });

  @override
  Future<Either<Failure, List<AppPosition>>> getAddressesSuggestions(
    String query,
  ) async {
    try {
      final suggestions = await geocodingDatasource.getAddressSuggestions(
        query,
      );
      final List<AppPosition> locations = suggestions.map((suggestion) {
        final name = suggestion['name'] ?? '';
        final city = suggestion['city'] ?? '';
        final state = suggestion['state'] ?? '';
        final country = suggestion['country'] ?? '';
        final lat = suggestion['lat'] ?? 0.0;
        final lon = suggestion['lon'] ?? 0.0;
        final address = [
          name,
          city,
          state,
          country,
        ].where((part) => part.isNotEmpty).join(', ');

        return AppPosition(latitude: lat, longitude: lon, address: address);
      }).toList();
      return Right(locations);
    } catch (e, stackTrace) {
      debugPrint('Error getting address suggestions: $e');
      debugPrint('$stackTrace');
      return Left(ServerFailure());
    }
  }

  @override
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
  }) async {
    try {
      final result = await businessDatasource.submitBusinessListing(
        businessId: businessId,
        name: name,
        description: description,
        category: category,
        address: address,
        latitude: latitude,
        longitude: longitude,
        image: image,
        phoneNumber: phoneNumber,
        hours: hours,
      );
      return Right(result);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationDuplicateException {
      return Left(BusinessRegistrationDuplicateFailure());
    } on BusinessRegistrationImageUploadException {
      return Left(BusinessRegistrationImageUploadFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } on BusinessRegistrationUnknownException {
      return Left(BusinessRegistrationUnknownFailure());
    } on BusinessRegistrationRuleException catch (e) {
      if (e.code == 'profile_required') {
        return Left(BusinessProfileRequiredFailure());
      }
      if (e.code == 'business_daily_limit' ||
          e.code == 'business_active_limit') {
        return Left(BusinessRegistrationLimitFailure(e.code));
      }
      return Left(BusinessRegistrationValidationFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(NetworkFailure());
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      return Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, bool>> checkIfOwner() async {
    try {
      final isOwner = await businessDatasource.checkIfOwner();
      return Right(isOwner);
    } catch (e) {
      if (isNetworkError(e)) return Left(NetworkFailure());
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      return Left(ServerFailure());
    }
  }

  @override
  Stream<String?> watchOwnedBusinessReviewState() {
    return businessDatasource.watchOwnedBusinessReviewState().handleError((
      Object error,
    ) {
      debugPrint('Owned business realtime error: $error');
    });
  }

  @override
  Future<Either<Failure, OwnedBusinessProfile?>> getOwnedBusiness() async {
    try {
      final data = await businessDatasource.getOwnedBusiness();
      if (data == null) {
        return const Right(null);
      }

      final images = (data['images'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false);
      final hours = (data['hours'] as List<dynamic>? ?? const [])
          .whereType<AppSchedule>()
          .toList(growable: false);

      final profile = OwnedBusinessProfile(
        id: data['business_id'] as String? ?? '',
        name: data['name'] as String? ?? '',
        description: data['description'] as String? ?? '',
        category: data['type'] as int? ?? 0,
        address: data['address'] as String? ?? '',
        phoneNumber: data['phone_number'] as String?,
        latitude: ((data['latitude'] as num?) ?? 0).toDouble(),
        longitude: ((data['longitude'] as num?) ?? 0).toDouble(),
        images: images,
        hours: hours,
        reviewStatus: BusinessReviewStatus.fromWire(data['status'] as String?),
        rejectionReason: _nonEmpty(data['rejection_reason'] as String?),
        pendingIssueCode: _nonEmpty(data['pending_issue_code'] as String?),
        submittedAt: _parseDate(data['submitted_at']),
        reviewedAt: _parseDate(data['reviewed_at']),
        publishedAt: _parseDate(data['published_at']),
        verifiedAt: _parseDate(data['verified_at']),
        appealRequestedAt: _parseDate(data['appeal_requested_at']),
      );
      return Right(profile);
    } catch (e) {
      if (isNetworkError(e)) return Left(NetworkFailure());
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      return Left(ServerFailure());
    }
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is! String) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  @override
  Future<Either<Failure, void>> submitBusinessForReview({
    required String businessId,
  }) async {
    try {
      await businessDatasource.submitBusinessForReview(businessId: businessId);
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> upsertBusinessName({
    required String businessId,
    required String name,
  }) async {
    try {
      await businessDatasource.upsertBusinessName(
        businessId: businessId,
        name: name,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> upsertBusinessDescription({
    required String businessId,
    required String description,
  }) async {
    try {
      await businessDatasource.upsertBusinessDescription(
        businessId: businessId,
        description: description,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> upsertBusinessLocation({
    required String businessId,
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    try {
      await businessDatasource.upsertBusinessLocation(
        businessId: businessId,
        address: address,
        latitude: latitude,
        longitude: longitude,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> upsertBusinessCategory({
    required String businessId,
    required int category,
  }) async {
    try {
      await businessDatasource.upsertBusinessCategory(
        businessId: businessId,
        category: category,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> insertBusinessImage({
    required String businessId,
    required BusinessImageData image,
  }) async {
    try {
      await businessDatasource.insertBusinessImage(
        businessId: businessId,
        image: image,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationImageUploadException {
      return Left(BusinessRegistrationImageUploadFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> reorderBusinessImages({
    required String businessId,
    required List<String> imageUrls,
  }) async {
    try {
      await businessDatasource.reorderBusinessImages(
        businessId: businessId,
        imageUrls: imageUrls,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteBusinessImage({
    required String businessId,
    required String imageUrl,
  }) async {
    try {
      await businessDatasource.deleteBusinessImage(
        businessId: businessId,
        imageUrl: imageUrl,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationImageUploadException {
      return Left(BusinessRegistrationImageUploadFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> upsertBusinessPhoneNumber({
    required String businessId,
    required String phoneNumber,
  }) async {
    try {
      await businessDatasource.upsertBusinessPhoneNumber(
        businessId: businessId,
        phoneNumber: phoneNumber,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteBusinessPhoneNumber({
    required String businessId,
  }) async {
    try {
      await businessDatasource.deleteBusinessPhoneNumber(
        businessId: businessId,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> upsertBusinessHours({
    required String businessId,
    required List<AppSchedule> hours,
  }) async {
    try {
      await businessDatasource.upsertBusinessHours(
        businessId: businessId,
        hours: hours,
      );
      return const Right(null);
    } on BusinessRegistrationUnauthorizedException {
      return Left(BusinessRegistrationUnauthorizedFailure());
    } on BusinessRegistrationValidationException {
      return Left(BusinessRegistrationValidationFailure());
    } on BusinessRegistrationNetworkException {
      return Left(BusinessRegistrationNetworkFailure());
    } catch (e) {
      if (isNetworkError(e)) return Left(BusinessRegistrationNetworkFailure());
      return Left(BusinessRegistrationUnknownFailure());
    }
  }

  @override
  Future<Either<Failure, BusinessPanelMetrics>> getBusinessPanelMetrics({
    required String businessId,
  }) async {
    try {
      final data = await businessDatasource.getBusinessPanelMetrics(
        businessId: businessId,
      );
      final metrics = BusinessPanelMetrics(
        averageRating: ((data['average_rating'] as num?) ?? 0).toDouble(),
        monthlyInteractions: (data['monthly_interactions'] as int?) ?? 0,
        favoriteCount: (data['favorite_count'] as int?) ?? 0,
      );
      return Right(metrics);
    } catch (e) {
      if (isNetworkError(e)) return Left(NetworkFailure());
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      return Left(ServerFailure());
    }
  }
}
