import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_anchored_position.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';
import 'package:ournego/shared/widgets/container_transform/show_ournego_window.dart';
import 'package:ournego/shared/widgets/ournego_popover_surface.dart';

enum _ImageAction { makePrimary, delete }

/// Photos of the business in one horizontal scroll. The first one is the main
/// photo: it cannot be dragged and nothing can be placed before it. The
/// others can be reordered by pressing and holding one and dragging it
/// sideways. Each photo has a menu (top right) to make it the main one or to
/// delete it.
class BusinessPanelGallery extends StatefulWidget {
  const BusinessPanelGallery({
    super.key,
    required this.images,
    required this.onDeleteImage,
    required this.onAddImage,
    required this.onMakePrimary,
    required this.onReorder,
  });

  final List<String> images;
  final ValueChanged<String> onDeleteImage;
  final VoidCallback onAddImage;

  /// Moves the photo to the first place.
  final ValueChanged<String> onMakePrimary;

  /// New order of all the photos (the main one first).
  final ValueChanged<List<String>> onReorder;

  @override
  State<BusinessPanelGallery> createState() => _BusinessPanelGalleryState();
}

class _BusinessPanelGalleryState extends State<BusinessPanelGallery> {
  static const double _tileWidth = 150;
  static const double _tileHeight = 160;
  static const double _tileRadius = 20;

  /// Local copy so a drop does not snap back while the new order is saved.
  late List<String> _images = List.of(widget.images);

  @override
  void didUpdateWidget(covariant BusinessPanelGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.images, widget.images)) {
      _images = List.of(widget.images);
    }
  }

  void _makePrimary(String url) {
    if (_images.isEmpty || _images.first == url) return;
    setState(() {
      _images = [url, ..._images.where((image) => image != url)];
    });
    widget.onMakePrimary(url);
  }

  void _reorder(int oldIndex, int newIndex) {
    // The list shown here starts after the main photo.
    final rest = _images.sublist(1);
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    final moved = rest.removeAt(oldIndex);
    rest.insert(newIndex, moved);
    setState(() => _images = [_images.first, ...rest]);
    widget.onReorder(List.of(_images));
  }

  Future<void> _openMenu(
    String url,
    ContainerTransformOriginController origin,
  ) async {
    final isPrimary = _images.first == url;
    final action = await showOurnegoPopover<_ImageAction>(
      context: context,
      anchor: origin,
      builder: (_) =>
          _ImageMenu(canMakePrimary: !isPrimary, canDelete: _images.length > 1),
    );
    switch (action) {
      case _ImageAction.makePrimary:
        _makePrimary(url);
      case _ImageAction.delete:
        widget.onDeleteImage(url);
      case null:
        break;
    }
  }

  Widget _tile(String url, {required bool isPrimary}) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasMenu = !isPrimary || _images.length > 1;
    return SizedBox(
      width: _tileWidth,
      height: _tileHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(_tileRadius),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_tileRadius),
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(Icons.broken_image_outlined, size: 30),
                    );
                  },
                ),
              ),
            ),
            if (isPrimary)
              Positioned(
                top: OurnegoSpacingTokens.xs,
                left: OurnegoSpacingTokens.xs,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OurnegoSpacingTokens.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(1000),
                  ),
                  child: Text(
                    'Principal',
                    style: OurnegoTextStyles.badge.copyWith(
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ),
              ),
            if (hasMenu)
              Positioned(
                top: OurnegoSpacingTokens.xs,
                right: OurnegoSpacingTokens.xs,
                child: ContainerTransformTrigger(
                  radius: 14,
                  builder: (context, origin) => OurnegoIconButton(
                    size: OurnegoIconButtonSize.s28,
                    icon: Icons.more_vert_rounded,
                    semanticLabel: 'Opciones de la imagen',
                    onPressed: () => _openMenu(url, origin),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_images.isEmpty) {
      return Column(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: OurnegoColorTokens.warning,
            size: 34,
          ),
          const SizedBox(height: OurnegoSpacingTokens.xs),
          const Text(
            'Debes agregar al menos una imagen de tu negocio.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: OurnegoSpacingTokens.sm),
          OurnegoButton.primary(
            size: OurnegoButtonSize.compact,
            label: 'Agregar imagen',
            icon: Icons.add_rounded,
            onPressed: widget.onAddImage,
          ),
        ],
      );
    }

    final rest = _images.sublist(1);
    // One horizontal scroll for the whole gallery: the main photo goes first
    // and scrolls with the others. Only the rest is reorderable, so nothing
    // can be placed before the main photo and it cannot be dragged.
    return SizedBox(
      height: _tileHeight,
      child: CustomScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(right: OurnegoSpacingTokens.xs),
              child: _tile(_images.first, isPrimary: true),
            ),
          ),
          SliverReorderableList(
            itemCount: rest.length,
            itemExtent: _tileWidth + OurnegoSpacingTokens.xs,
            onReorder: _reorder,
            proxyDecorator: (child, index, animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final t = Curves.easeOut.transform(animation.value);
                  return Transform.scale(
                    scale: 1 + 0.06 * t,
                    child: Material(
                      color: Colors.transparent,
                      elevation: 10 * t,
                      shadowColor: Colors.black,
                      borderRadius: BorderRadius.circular(_tileRadius),
                      child: child,
                    ),
                  );
                },
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final url = rest[index];
              return ReorderableDelayedDragStartListener(
                key: ValueKey(url),
                index: index,
                child: Padding(
                  padding: const EdgeInsets.only(
                    right: OurnegoSpacingTokens.xs,
                  ),
                  child: _tile(url, isPrimary: false),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Options of a photo: make it the main one, delete it (in red).
class _ImageMenu extends StatelessWidget {
  const _ImageMenu({required this.canMakePrimary, required this.canDelete});

  final bool canMakePrimary;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget item({
      required IconData icon,
      required String label,
      required Color color,
      required _ImageAction action,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.of(context).pop(action),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OurnegoTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ContainerTransformAnchoredPosition(
      child: Material(
        key: const ValueKey('galleryImageMenu'),
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: OurnegoPopoverSurface(
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (canMakePrimary)
                    item(
                      icon: Icons.star_outline_rounded,
                      label: 'Hacer principal',
                      color: colorScheme.onSurface,
                      action: _ImageAction.makePrimary,
                    ),
                  if (canDelete)
                    item(
                      icon: Icons.delete_outline_rounded,
                      label: 'Eliminar',
                      color: colorScheme.error,
                      action: _ImageAction.delete,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
