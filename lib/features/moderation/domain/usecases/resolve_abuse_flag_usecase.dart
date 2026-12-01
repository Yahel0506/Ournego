import 'package:dartz/dartz.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/moderation/domain/repositories/moderation_repository.dart';

class ResolveAbuseFlagUsecase {
  final ModerationRepository repository;

  ResolveAbuseFlagUsecase({required this.repository});

  Future<Either<Failure, void>> call({
    required int flagId,
    required bool release,
  }) => repository.resolveAbuseFlag(flagId: flagId, release: release);
}
