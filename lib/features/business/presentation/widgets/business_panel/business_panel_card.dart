import 'package:flutter/material.dart';

import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';

/// Fully opaque rounded card of the business panel: surface fill and a solid
/// 1 px border (the outline at 30% already blended over the surface).
class BusinessPanelCard extends StatelessWidget {
  const BusinessPanelCard({
    super.key,
    required this.child,
    this.height,
    this.padding,
  });

  /// Fixed height, or null to fit the content.
  final double? height;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  /// Solid border color for the cards, equal to outline @30% over surface.
  static Color borderColor(ColorScheme colorScheme) => Color.alphaBlend(
    colorScheme.outline.withValues(alpha: 0.3),
    colorScheme.surface,
  );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(OurnegoRadiusTokens.container),
        border: Border.all(color: borderColor(colorScheme)),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Scales its child to 0.97 while pressed (disabled with reduced motion).
class BusinessPanelPressScale extends StatefulWidget {
  const BusinessPanelPressScale({
    super.key,
    required this.onTap,
    required this.child,
    this.semanticLabel,
  });

  final VoidCallback onTap;
  final Widget child;
  final String? semanticLabel;

  @override
  State<BusinessPanelPressScale> createState() =>
      _BusinessPanelPressScaleState();
}

class _BusinessPanelPressScaleState extends State<BusinessPanelPressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _pressed && !reduce ? 0.97 : 1,
          duration: reduce ? Duration.zero : const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Plain pencil that tells the content can be edited. It is not a button: the
/// whole tile it sits in is what gets tapped.
class BusinessPanelEditHint extends StatelessWidget {
  const BusinessPanelEditHint({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Icon(
        Icons.edit_rounded,
        size: size,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
      ),
    );
  }
}
