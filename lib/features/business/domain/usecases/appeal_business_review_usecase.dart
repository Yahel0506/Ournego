import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';

class AppealBusinessReviewUsecase {
  final BusinessTrustRepository repository;

  AppealBusinessReviewUsecase({required this.repository});

  Future<Either<Failure, Unit>> call({required String businessId}) =>
      repository.appealReview(businessId: businessId);
}
