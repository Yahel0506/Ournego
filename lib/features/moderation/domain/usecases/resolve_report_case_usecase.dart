import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/features/moderation/domain/repositories/moderation_repository.dart';

class ResolveReportCaseUsecase {
  final ModerationRepository repository;

  ResolveReportCaseUsecase({required this.repository});

  Future<Either<Failure, void>> call({
    required String businessId,
    required ReportCaseDecision decision,
    String? reason,
  }) {
    final trimmed = reason?.trim();
    if (decision == ReportCaseDecision.uphold &&
        (trimmed == null || trimmed.isEmpty)) {
      return Future.value(Left(ModerationReasonRequiredFailure()));
    }
    return repository.resolveReportCase(
      businessId: businessId,
      decision: decision,
      reason: trimmed == null || trimmed.isEmpty ? null : trimmed,
    );
  }
}
