import 'package:dartz/dartz.dart';
import 'package:ournego/core/failures.dart';
import 'package:ournego/features/business/domain/repositories/business_repository.dart';

/// Saves the order of the photos of a business; the first one is the main
/// photo.
class ReorderBusinessImagesUsecase {
  final BusinessRepository repository;

  ReorderBusinessImagesUsecase({required this.repository});

  Future<Either<Failure, void>> call({
    required String businessId,
    required List<String> imageUrls,
  }) async {
    return repository.reorderBusinessImages(
      businessId: businessId,
      imageUrls: imageUrls,
    );
  }
}
