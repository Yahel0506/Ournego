import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';

/// In-memory trust repository: fixed progress and report summary, and a record
/// of the appeals sent.
class FakeBusinessTrustRepository implements BusinessTrustRepository {
  FakeBusinessTrustRepository(
    this.progress, {
    this.summary = const {},
    this.appealFailure,
  });

  final BusinessVerificationProgress progress;
  final Map<BusinessReportReason, int> summary;
  Failure? appealFailure;
  final List<String> appeals = [];

  @override
  Future<Either<Failure, BusinessVerificationProgress>>
  getVerificationProgress({required String businessId}) async =>
      Right(progress);

  @override
  Future<Either<Failure, Unit>> appealReview({
    required String businessId,
  }) async {
    appeals.add(businessId);
    final failure = appealFailure;
    return failure == null ? const Right(unit) : Left(failure);
  }

  @override
  Future<Either<Failure, Map<BusinessReportReason, int>>> getOpenReportSummary({
    required String businessId,
  }) async => Right(summary);
}
