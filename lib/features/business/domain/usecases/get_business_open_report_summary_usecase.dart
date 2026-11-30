import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';

class GetBusinessOpenReportSummaryUsecase {
  final BusinessTrustRepository repository;

  GetBusinessOpenReportSummaryUsecase({required this.repository});

  Future<Either<Failure, Map<BusinessReportReason, int>>> call({
    required String businessId,
  }) => repository.getOpenReportSummary(businessId: businessId);
}
