import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/core/network/network_error_classifier.dart';
import 'package:ournego/features/business/data/datasources/business_trust_supabase_datasource.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';

class BusinessTrustRepositoryImpl implements BusinessTrustRepository {
  final BusinessTrustSupabaseDatasource datasource;

  BusinessTrustRepositoryImpl({required this.datasource});

  @override
  Future<Either<Failure, BusinessVerificationProgress>>
  getVerificationProgress({required String businessId}) async {
    try {
      return Right(
        await datasource.getVerificationProgress(businessId: businessId),
      );
    } catch (e) {
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      if (isNetworkError(e)) return Left(NetworkFailure());
      return Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> appealReview({
    required String businessId,
  }) async {
    try {
      await datasource.appealReview(businessId: businessId);
      return const Right(unit);
    } catch (e) {
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      if (isNetworkError(e)) return Left(NetworkFailure());
      return Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, Map<BusinessReportReason, int>>> getOpenReportSummary({
    required String businessId,
  }) async {
    try {
      final raw = await datasource.getOpenReportSummary(businessId: businessId);
      final summary = <BusinessReportReason, int>{};
      for (final entry in raw.entries) {
        final reason = BusinessReportReason.tryFromWire(entry.key);
        if (reason != null) summary[reason] = entry.value;
      }
      return Right(summary);
    } catch (e) {
      if (isSessionExpiredError(e)) return Left(SessionExpiredFailure());
      if (isNetworkError(e)) return Left(NetworkFailure());
      return Left(ServerFailure());
    }
  }
}
