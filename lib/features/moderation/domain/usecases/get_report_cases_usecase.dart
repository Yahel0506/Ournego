import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/features/moderation/domain/repositories/moderation_repository.dart';

class GetReportCasesUsecase {
  final ModerationRepository repository;

  GetReportCasesUsecase({required this.repository});

  Future<Either<Failure, List<ReportCase>>> call() =>
      repository.getReportCases();
}
