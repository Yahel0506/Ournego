import 'package:flutter/material.dart';

import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_description_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_gallery.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_identity_header.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_info_grid.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_location_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_section_header.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';

/// Content of the edit screen: sections laid out on the page (no outer card),
/// each with its icon, and every fact of the main information shown and edited
/// on its own.
class BusinessPanelPreviewCard extends StatelessWidget {
  const BusinessPanelPreviewCard({
    super.key,
    required this.ownedBusiness,
    required this.onEditName,
    required this.onEditCategory,
    required this.onEditDescription,
    required this.onAddGalleryImage,
    required this.onDeleteGalleryImage,
    required this.onMakePrimaryGalleryImage,
    required this.onReorderGalleryImages,
    required this.onEditLocation,
    required this.onEditPhone,
    required this.onEditHours,
  });

  final OwnedBusinessProfile ownedBusiness;
  final ValueChanged<ContainerTransformOriginController> onEditName;
  final ValueChanged<ContainerTransformOriginController> onEditCategory;
  final ValueChanged<ContainerTransformOriginController> onEditDescription;
  final VoidCallback onAddGalleryImage;
  final ValueChanged<String> onDeleteGalleryImage;
  final ValueChanged<String> onMakePrimaryGalleryImage;
  final ValueChanged<List<String>> onReorderGalleryImages;
  final VoidCallback onEditLocation;
  final ValueChanged<ContainerTransformOriginController> onEditPhone;
  final ValueChanged<ContainerTransformOriginController> onEditHours;

  static const double _blockGap = 20;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessPanelIdentityHeader(
          ownedBusiness: ownedBusiness,
          onEditName: onEditName,
          onEditCategory: onEditCategory,
        ),
        const SizedBox(height: _blockGap),
        BusinessPanelDescriptionCard(
          description: ownedBusiness.description,
          onEdit: onEditDescription,
        ),
        const SizedBox(height: _blockGap),
        BusinessPanelSectionHeader(
          title: 'Galería',
          icon: Icons.photo_library_rounded,
          onEdit: onAddGalleryImage,
          actionIcon: Icons.add_rounded,
        ),
        const SizedBox(height: 14),
        BusinessPanelGallery(
          images: ownedBusiness.images,
          onDeleteImage: onDeleteGalleryImage,
          onAddImage: onAddGalleryImage,
          onMakePrimary: onMakePrimaryGalleryImage,
          onReorder: onReorderGalleryImages,
        ),
        const SizedBox(height: _blockGap),
        BusinessPanelLocationCard(
          address: ownedBusiness.address,
          latitude: ownedBusiness.latitude,
          longitude: ownedBusiness.longitude,
          onEdit: onEditLocation,
        ),
        const SizedBox(height: _blockGap),
        BusinessPanelInfoGrid(
          ownedBusiness: ownedBusiness,
          onEditPhone: onEditPhone,
          onEditHours: onEditHours,
        ),
      ],
    );
  }
}
