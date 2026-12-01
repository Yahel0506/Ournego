import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/shared/widgets/buttons/ournego_button_tokens.dart';

/// One option of an [OurnegoBrickGroup].
class OurnegoBrick {
  const OurnegoBrick({
    this.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
    this.color,
    this.subtitle,
    this.trailing,
    this.chevron = false,
  });

  final Key? key;
  final String label;

  /// Null disables the brick.
  final VoidCallback? onTap;
  final IconData? icon;

  /// Marks the chosen option of a single-choice group: tinted and checked.
  final bool selected;

  /// Second line, smaller, under the label.
  final String? subtitle;

  /// Replaces the check and the chevron, for example with a switch.
  final Widget? trailing;

  /// Shows a chevron: the brick opens another screen.
  final bool chevron;

  /// Text and icon color, for example the error color of a destructive option.
  final Color? color;
}

/// The options of one section, drawn like the groups of the settings dialog:
/// bricks of a single rounded rectangle with generous outer corners, small
/// corners between bricks and a thin gap that separates them.
class OurnegoBrickGroup extends StatelessWidget {
  const OurnegoBrickGroup({super.key, required this.bricks});

  static const double _outerRadius = 18;
  static const double _innerRadius = 4;
  static const double _gap = 2;

  final List<OurnegoBrick> bricks;

  BorderRadius _radiusFor(int index) {
    const outer = Radius.circular(_outerRadius);
    const inner = Radius.circular(_innerRadius);
    return BorderRadius.vertical(
      top: index == 0 ? outer : inner,
      bottom: index == bricks.length - 1 ? outer : inner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A touch off the dialog's face, so each brick reads as its own piece.
    final face = Color.alphaBlend(
      scheme.onSurface.withValues(alpha: 0.07),
      OurnegoGlassPalette.navFace(scheme),
    );
    final selectedFace = Color.alphaBlend(
      scheme.primary.withValues(alpha: 0.2),
      face,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < bricks.length; i++) ...[
          if (i > 0) const SizedBox(height: _gap),
          _BrickTile(
            brick: bricks[i],
            face: bricks[i].selected ? selectedFace : face,
            radius: _radiusFor(i),
          ),
        ],
      ],
    );
  }
}

class _BrickTile extends StatelessWidget {
  const _BrickTile({
    required this.brick,
    required this.face,
    required this.radius,
  });

  final OurnegoBrick brick;
  final Color face;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = brick.color ?? scheme.onSurface;
    return Material(
      key: brick.key,
      color: face,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: ListTile(
        leading: brick.icon == null
            ? null
            : Icon(brick.icon, color: foreground),
        title: Text(
          brick.label,
          style: OurnegoTextStyles.body.copyWith(
            color: foreground,
            fontWeight: brick.selected ? FontWeight.w600 : null,
          ),
        ),
        subtitle: brick.subtitle == null
            ? null
            : Text(
                brick.subtitle!,
                style: OurnegoTextStyles.caption.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
        trailing:
            brick.trailing ??
            (brick.selected
                ? Icon(Icons.check_rounded, color: scheme.primary)
                : brick.chevron
                ? Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  )
                : null),
        selected: brick.selected,
        visualDensity: VisualDensity.compact,
        onTap: brick.onTap,
      ),
    );
  }
}
