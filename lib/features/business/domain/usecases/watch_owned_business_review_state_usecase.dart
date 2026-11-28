import 'package:ournego/features/business/domain/repositories/business_repository.dart';

class WatchOwnedBusinessReviewStateUsecase {
  final BusinessRepository repository;

  WatchOwnedBusinessReviewStateUsecase({required this.repository});

  Stream<String?> call() => repository.watchOwnedBusinessReviewState();
}
