import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/features/auth/presentation/providers/auth_providers.dart';
import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/map/presentation/providers/map_providers.dart';
import 'package:ournego/features/business/domain/entities/business_image_data.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/pages/components/business_hours_picker.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_header.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_background.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_labels.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_name_row.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_preview_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_shortcuts.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_stats.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_status_badge.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_review_status_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_states.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/dialogs/location_editor_dialog.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/models/location_editor_result.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_alert_dialog.dart';
import 'package:ournego/shared/widgets/ournego_form_dialog.dart';
import 'package:ournego/shared/widgets/ournego_inputs.dart';
import 'package:ournego/shared/widgets/ournego_snackbars.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';

class BusinessPanelDashboardWidget extends ConsumerStatefulWidget {
  const BusinessPanelDashboardWidget({super.key});

  @override
  ConsumerState<BusinessPanelDashboardWidget> createState() =>
      _BusinessPanelDashboardWidgetState();
}

class _BusinessPanelDashboardWidgetState
    extends ConsumerState<BusinessPanelDashboardWidget> {
  bool _isEditorExpanded = false;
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

  Future<void> _editIdentity(
    OwnedBusinessProfile business,
    ContainerTransformOriginController origin,
  ) async {
    final nameController = TextEditingController(text: business.name);
    final descriptionController = TextEditingController(
      text: business.description,
    );
    int category = business.category;

    final didConfirm = await showOurnegoDialog<bool>(
      context: context,
      origin: origin,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return OurnegoFormDialog(
              title: 'Editar informacion',
              primaryAction: OurnegoDialogAction(
                label: 'Guardar',
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              secondaryAction: OurnegoDialogAction(
                label: 'Cancelar',
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OurnegoInputField(
                    controller: nameController,
                    labelText: 'Nombre del negocio',
                  ),
                  const SizedBox(height: OurnegoSpacingTokens.sm),
                  OurnegoInputField(
                    controller: descriptionController,
                    labelText: 'Descripcion',
                    maxLines: 3,
                  ),
                  const SizedBox(height: OurnegoSpacingTokens.sm),
                  DropdownButtonFormField<int>(
                    initialValue: category,
                    items: categoryOptions,
                    onChanged: (value) {
                      setStateDialog(() => category = value ?? category);
                    },
                    decoration: OurnegoInputDecorations.filled(
                      context: dialogContext,
                      labelText: 'Categoria',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (didConfirm != true) return;
    await _runMutation(
      () async {
        final upsertName = ref.read(upsertBusinessNameUsecaseProvider);
        final upsertDescription = ref.read(
          upsertBusinessDescriptionUsecaseProvider,
        );
        final upsertCategory = ref.read(upsertBusinessCategoryUsecaseProvider);

        final name = nameController.text.trim();
        final description = descriptionController.text.trim();
        if (name.isNotEmpty && name != business.name) {
          final result = await upsertName(businessId: business.id, name: name);
          if (result.isLeft()) throw Exception('upsert name failed');
        }
        if (description != business.description) {
          final result = await upsertDescription(
            businessId: business.id,
            description: description,
          );
          if (result.isLeft()) throw Exception('upsert description failed');
        }
        if (category != business.category) {
          final result = await upsertCategory(
            businessId: business.id,
            category: category,
          );
          if (result.isLeft()) throw Exception('upsert category failed');
        }
      },
      business: business,
      changesPublicData: true,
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

  Future<void> _requestReview(OwnedBusinessProfile business) async {
    final didConfirm = await showOurnegoDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return OurnegoAlertDialog(
          title: 'Enviar a revisión',
          content:
              'Revisaremos tu negocio antes de publicarlo en el mapa. '
              'Mientras tanto no será visible para otras personas.',
          primaryAction: OurnegoDialogAction(
            label: 'Enviar',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          secondaryAction: OurnegoDialogAction(
            label: 'Cancelar',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
        );
      },
    );
    if (didConfirm != true || !mounted || _isSaving) return;

    setState(() => _isSaving = true);
    final result = await ref
        .read(submitBusinessForReviewUsecaseProvider)
        .call(businessId: business.id);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ref.invalidate(ownedBusinessProvider);
    ref.invalidate(prefetchedBusinessProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      OurnegoSnackbars.info(
        context,
        result.isRight()
            ? 'Solicitud enviada. Te mostraremos aquí el resultado de la '
                  'revisión.'
            : 'No se pudo enviar la solicitud. Intenta nuevamente.',
      ),
    );
  }

  void _comingSoon(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(OurnegoSnackbars.info(context, message));
  }

  @override
  Widget build(BuildContext context) {
    final isLogged = ref.watch(authSessionStatusProvider);
    final padding = MediaQuery.paddingOf(context);
    final ownedBusinessAsync = ref.watch(ownedBusinessProvider);
    final ownedBusiness = ownedBusinessAsync.value;
    // The design places the pill at 40 px; never above the status bar.
    final headerTop = padding.top > 40 ? padding.top : 40.0;

    return Scaffold(
      body: Stack(
        children: [
          // Backdrop and content scroll as one surface.
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: BusinessPanelBackground(
                          photoUrl: ownedBusiness?.images.firstOrNull,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          headerTop + 150,
                          24,
                          88 + padding.bottom,
                        ),
                        child: ownedBusinessAsync.when(
                          loading: () => const BusinessPanelLoadingState(),
                          error: (error, stackTrace) => BusinessPanelErrorState(
                            onRetry: () =>
                                ref.invalidate(ownedBusinessProvider),
                          ),
                          data: (business) {
                            if (business == null) {
                              return const BusinessPanelEmptyState();
                            }
                            return _content(business);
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
            top: headerTop,
            child: BusinessPanelHeader(isLogged: isLogged),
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

  Widget _content(OwnedBusinessProfile business) {
    // Fetch the public listing ahead so "see as a customer" opens instantly.
    ref.watch(prefetchedBusinessProvider(business.id));
    final status = business.reviewStatus;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessPanelStatusBadge(status: status),
        const SizedBox(height: 12),
        BusinessPanelNameRow(businessId: business.id, name: business.name),
        if (status != BusinessReviewStatus.approved) ...[
          const SizedBox(height: 16),
          BusinessPanelReviewStatusCard(
            ownedBusiness: business,
            onRequestReview: _isSaving ? null : () => _requestReview(business),
          ),
        ],
        const SizedBox(height: 20),
        BusinessPanelStats(businessId: business.id),
        const SizedBox(height: 24),
        OurnegoButton.primary(
          key: const Key('editBusinessButton'),
          size: OurnegoButtonSize.large,
          expanded: true,
          label: 'Editar mi negocio',
          icon: Icons.edit_outlined,
          trailingIcon: _isEditorExpanded
              ? Icons.keyboard_arrow_down_rounded
              : Icons.chevron_right_rounded,
          onPressed: () =>
              setState(() => _isEditorExpanded = !_isEditorExpanded),
        ),
        AnimatedSize(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _isEditorExpanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: BusinessPanelPreviewCard(
                    ownedBusiness: business,
                    onEditIdentity: (origin) => _editIdentity(business, origin),
                    onAddGalleryImage: () => _addGalleryImage(business),
                    onDeleteGalleryImage: (imageUrl) => _deleteGalleryImage(
                      business: business,
                      imageUrl: imageUrl,
                    ),
                    onEditLocation: () => _editLocation(business),
                    onEditPhone: (origin) => _editPhone(business, origin),
                    onEditHours: (origin) => _editHours(business, origin),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 29),
        BusinessPanelShortcuts(
          onCatalogTap: () => _comingSoon('Catálogo estará disponible pronto.'),
          onCenterTap: () =>
              _comingSoon('Mi centro se habilitará en la siguiente fase.'),
        ),
      ],
    );
  }
}
