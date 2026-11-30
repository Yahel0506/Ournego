import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';

class GetBusinessVerificationProgressUsecase {
  final BusinessTrustRepository repository;

  GetBusinessVerificationProgressUsecase({required this.repository});

  Future<Either<Failure, BusinessVerificationProgress>> call({
    required String businessId,
  }) {
    return repository.getVerificationProgress(businessId: businessId);
  }
}
