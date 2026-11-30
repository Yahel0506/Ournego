import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';

abstract class BusinessTrustRepository {
  /// Aggregate verification progress of a listing the caller owns.
  Future<Either<Failure, BusinessVerificationProgress>>
  getVerificationProgress({required String businessId});
}
