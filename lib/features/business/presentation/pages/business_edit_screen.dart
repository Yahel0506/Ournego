import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/business/domain/entities/business_image_data.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/pages/components/business_hours_picker.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_background.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_category_popover.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_labels.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_preview_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_states.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/dialogs/location_editor_dialog.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/models/location_editor_result.dart';
import 'package:ournego/features/map/presentation/providers/map_providers.dart';
import 'package:ournego/shared/widgets/animated_background.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';
import 'package:ournego/shared/widgets/ournego_alert_dialog.dart';
import 'package:ournego/shared/widgets/ournego_form_dialog.dart';
import 'package:ournego/shared/widgets/ournego_inputs.dart';
import 'package:ournego/shared/widgets/ournego_snackbars.dart';

/// Separate screen to edit the business: identity, gallery, location, phone
/// and hours.
class BusinessEditScreen extends ConsumerStatefulWidget {
  const BusinessEditScreen({super.key});

  @override
  ConsumerState<BusinessEditScreen> createState() => _BusinessEditScreenState();
}

class _BusinessEditScreenState extends ConsumerState<BusinessEditScreen> {
  bool _isSaving = false;
  final ImagePicker _imagePicker = ImagePicker();

  /// Runs a save. [business] and [changesPublicData] let the confirmation say
  /// when the edit sends a published listing back to review (OUR-112): the
  /// server does it for name, description, category, address and
  /// photos, not for phone or hours.
  Future<void> _runMutation(
    Future<void> Function() action, {
    OwnedBusinessProfile? business,
    bool changesPublicData = false,
  }) async {
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      await action();
      if (!mounted) return;
      ref.invalidate(ownedBusinessProvider);
      ref.invalidate(prefetchedBusinessProvider);
      ref.invalidate(isOwnerProvider);
      final backToReview =
          changesPublicData &&
          business?.reviewStatus == BusinessReviewStatus.approved;
      ScaffoldMessenger.of(context).showSnackBar(
        OurnegoSnackbars.info(
          context,
          backToReview
              ? 'Cambios guardados. Tu negocio volvió a revisión y se '
                    'publicará de nuevo cuando sea aprobado.'
              : 'Cambios guardados.',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        OurnegoSnackbars.info(
          context,
          'No se pudo guardar. Intenta nuevamente.',
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editName(
    OwnedBusinessProfile business,
    ContainerTransformOriginController origin,
  ) async {
    final controller = TextEditingController(text: business.name);
    final didConfirm = await _confirmDialog(
      origin: origin,
      title: 'Editar nombre',
      child: OurnegoInputField(
        controller: controller,
        labelText: 'Nombre del negocio',
      ),
    );
    if (didConfirm != true) return;

    await _runMutation(
      () async {
        final name = controller.text.trim();
        if (name.isEmpty || name == business.name) return;
        final result = await ref.read(upsertBusinessNameUsecaseProvider)(
          businessId: business.id,
          name: name,
        );
        if (result.isLeft()) throw Exception('upsert name failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  Future<void> _editDescription(
    OwnedBusinessProfile business,
    ContainerTransformOriginController origin,
  ) async {
    final controller = TextEditingController(text: business.description);
    final didConfirm = await _confirmDialog(
      origin: origin,
      title: 'Editar descripción',
      child: OurnegoInputField(
        controller: controller,
        labelText: 'Descripcion',
        maxLines: 4,
      ),
    );
    if (didConfirm != true) return;

    await _runMutation(
      () async {
        final description = controller.text.trim();
        if (description == business.description) return;
        final result = await ref.read(upsertBusinessDescriptionUsecaseProvider)(
          businessId: business.id,
          description: description,
        );
        if (result.isLeft()) throw Exception('upsert description failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  /// The category is picked from a dropdown that grows out of its badge.
  Future<void> _editCategory(
    OwnedBusinessProfile business,
    ContainerTransformOriginController origin,
  ) async {
    final category = await showOurnegoPopover<int>(
      context: context,
      anchor: origin,
      builder: (_) => BusinessPanelCategoryPopover(selected: business.category),
    );
    if (category == null || category == business.category) return;

    await _runMutation(
      () async {
        final result = await ref.read(upsertBusinessCategoryUsecaseProvider)(
          businessId: business.id,
          category: category,
        );
        if (result.isLeft()) throw Exception('upsert category failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  /// Save/cancel dialog that grows out of [origin]; true when saved.
  Future<bool?> _confirmDialog({
    required ContainerTransformOriginController origin,
    required String title,
    required Widget child,
  }) {
    return showOurnegoDialog<bool>(
      context: context,
      origin: origin,
      builder: (dialogContext) => OurnegoFormDialog(
        title: title,
        primaryAction: OurnegoDialogAction(
          label: 'Guardar',
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        secondaryAction: OurnegoDialogAction(
          label: 'Cancelar',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        child: child,
      ),
    );
  }

  Future<void> _editLocation(OwnedBusinessProfile business) async {
    final result = await showOurnegoDialog<LocationEditorResult>(
      context: context,
      builder: (dialogContext) {
        return LocationEditorDialog(
          initialAddress: business.address,
          initialLatitude: business.latitude,
          initialLongitude: business.longitude,
        );
      },
    );
    if (result == null) return;

    await _runMutation(
      () async {
        final nextAddress = result.address.trim();
        final changed =
            nextAddress != business.address ||
            result.latitude != business.latitude ||
            result.longitude != business.longitude;
        if (!changed || nextAddress.isEmpty) {
          return;
        }
        final upsertLocation = ref.read(upsertBusinessLocationUsecaseProvider);
        final updateResult = await upsertLocation(
          businessId: business.id,
          address: nextAddress,
          latitude: result.latitude,
          longitude: result.longitude,
        );
        if (updateResult.isLeft()) throw Exception('upsert location failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  Future<void> _editPhone(
    OwnedBusinessProfile business,
    ContainerTransformOriginController origin,
  ) async {
    final controller = TextEditingController(text: business.phoneNumber ?? '');
    final didConfirm = await showOurnegoDialog<bool>(
      context: context,
      origin: origin,
      builder: (dialogContext) {
        return OurnegoFormDialog(
          title: 'Editar telefono',
          primaryAction: OurnegoDialogAction(
            label: 'Guardar',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          secondaryAction: OurnegoDialogAction(
            label: 'Cancelar',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          child: OurnegoInputField(
            controller: controller,
            keyboardType: TextInputType.phone,
            labelText: 'Telefono',
            hintText: '1234 567 8900',
          ),
        );
      },
    );
    if (didConfirm != true) return;

    await _runMutation(
      () async {
        final nextPhone = controller.text.trim();
        if (nextPhone == (business.phoneNumber ?? '')) return;
        if (nextPhone.isEmpty) {
          final deleteUsecase = ref.read(
            deleteBusinessPhoneNumberUsecaseProvider,
          );
          final result = await deleteUsecase(businessId: business.id);
          if (result.isLeft()) throw Exception('delete phone failed');
        } else {
          final upsertUsecase = ref.read(
            upsertBusinessPhoneNumberUsecaseProvider,
          );
          final result = await upsertUsecase(
            businessId: business.id,
            phoneNumber: nextPhone,
          );
          if (result.isLeft()) throw Exception('upsert phone failed');
        }
      },
      business: business,
      changesPublicData: false,
    );
  }

  Future<void> _editHours(
    OwnedBusinessProfile business,
    ContainerTransformOriginController origin,
  ) async {
    final draft = buildScheduleMap(business.hours);
    final didConfirm = await showOurnegoDialog<bool>(
      context: context,
      origin: origin,
      builder: (dialogContext) {
        return OurnegoFormDialog(
          title: 'Editar horarios',
          maxWidth: 420,
          primaryAction: OurnegoDialogAction(
            label: 'Guardar',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          secondaryAction: OurnegoDialogAction(
            label: 'Cancelar',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          child: Column(
            children: List.generate(7, (day) {
              return Padding(
                padding: const EdgeInsets.only(bottom: OurnegoSpacingTokens.xs),
                child: BusinessHoursPicker(
                  day: day,
                  initialSchedule: draft[day],
                  onChanged: (schedule) {
                    draft[day] = schedule;
                  },
                ),
              );
            }),
          ),
        );
      },
    );
    if (didConfirm != true) return;

    await _runMutation(() async {
      final schedules = draft.values.whereType<AppSchedule>().toList()
        ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
      final upsertHours = ref.read(upsertBusinessHoursUsecaseProvider);
      final result = await upsertHours(
        businessId: business.id,
        hours: schedules,
      );
      if (result.isLeft()) throw Exception('upsert hours failed');
    });
  }

  Future<void> _addGalleryImage(OwnedBusinessProfile business) async {
    final pickedImage = await _imagePicker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedImage == null) return;
    final bytes = await pickedImage.readAsBytes();
    if (bytes.isEmpty) return;

    await _runMutation(
      () async {
        final insertUsecase = ref.read(insertBusinessImageUsecaseProvider);
        final result = await insertUsecase(
          businessId: business.id,
          image: BusinessImageData(
            bytes: bytes,
            fileName: pickedImage.name,
            mimeType: pickedImage.mimeType,
          ),
        );
        if (result.isLeft()) throw Exception('insert image failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  Future<void> _reorderGalleryImages({
    required OwnedBusinessProfile business,
    required List<String> imageUrls,
  }) async {
    await _runMutation(
      () async {
        final result = await ref.read(reorderBusinessImagesUsecaseProvider)(
          businessId: business.id,
          imageUrls: imageUrls,
        );
        if (result.isLeft()) throw Exception('reorder images failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  Future<void> _deleteGalleryImage({
    required OwnedBusinessProfile business,
    required String imageUrl,
  }) async {
    await _runMutation(
      () async {
        final deleteUsecase = ref.read(deleteBusinessImageUsecaseProvider);
        final result = await deleteUsecase(
          businessId: business.id,
          imageUrl: imageUrl,
        );
        if (result.isLeft()) throw Exception('delete image failed');
      },
      business: business,
      changesPublicData: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ownedBusinessAsync = ref.watch(ownedBusinessProvider);
    final padding = MediaQuery.paddingOf(context);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: RepaintBoundary(
                            child: AnimatedBackground(
                              blobs: BusinessPanelBackground.largeBlobs,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          padding.top + 16 + 56 + 16,
                          24,
                          32 + padding.bottom,
                        ),
                        child: ownedBusinessAsync.when(
                          skipLoadingOnReload: true,
                          loading: () => const BusinessPanelLoadingState(),
                          error: (error, stackTrace) => BusinessPanelErrorState(
                            onRetry: () =>
                                ref.invalidate(ownedBusinessProvider),
                          ),
                          data: (business) {
                            if (business == null) {
                              return const BusinessPanelEmptyState();
                            }
                            return BusinessPanelPreviewCard(
                              ownedBusiness: business,
                              onEditName: (origin) =>
                                  _editName(business, origin),
                              onEditCategory: (origin) =>
                                  _editCategory(business, origin),
                              onEditDescription: (origin) =>
                                  _editDescription(business, origin),
                              onAddGalleryImage: () =>
                                  _addGalleryImage(business),
                              onMakePrimaryGalleryImage: (url) =>
                                  _reorderGalleryImages(
                                    business: business,
                                    imageUrls: [
                                      url,
                                      ...business.images.where(
                                        (image) => image != url,
                                      ),
                                    ],
                                  ),
                              onReorderGalleryImages: (urls) =>
                                  _reorderGalleryImages(
                                    business: business,
                                    imageUrls: urls,
                                  ),
                              onDeleteGalleryImage: (imageUrl) =>
                                  _deleteGalleryImage(
                                    business: business,
                                    imageUrl: imageUrl,
                                  ),
                              onEditLocation: () => _editLocation(business),
                              onEditPhone: (origin) =>
                                  _editPhone(business, origin),
                              onEditHours: (origin) =>
                                  _editHours(business, origin),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: padding.top + 16,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  OurnegoIconButton(
                    size: OurnegoIconButtonSize.s44,
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Volver',
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: OurnegoSpacingTokens.sm),
                  Expanded(
                    child: Text(
                      'Editar mi negocio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OurnegoTextStyles.header,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isSaving)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x55000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}
