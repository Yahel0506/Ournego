import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';

abstract class BusinessTrustRepository {
  /// Aggregate verification progress of a listing the caller owns.
  Future<Either<Failure, BusinessVerificationProgress>>
  getVerificationProgress({required String businessId});

  /// Asks moderation to review a hidden listing. Only one appeal exists per
  /// hidden situation: repeating the call succeeds without a second one.
  Future<Either<Failure, Unit>> appealReview({required String businessId});

  /// How many open reports each reason has on an owned listing. Only counts:
  /// who reported and what they wrote are never exposed to the owner.
  Future<Either<Failure, Map<BusinessReportReason, int>>> getOpenReportSummary({
    required String businessId,
  });
}
