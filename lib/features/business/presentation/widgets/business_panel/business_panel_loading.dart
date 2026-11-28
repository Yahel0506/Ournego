import 'package:flutter/material.dart';

import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';

/// Placeholder with the shape of the "Mi negocio" content, shown while the
/// data loads: a soft light sweep crosses the blocks (static with reduced
/// motion).
class BusinessPanelSkeleton extends StatefulWidget {
  const BusinessPanelSkeleton({super.key});

  @override
  State<BusinessPanelSkeleton> createState() => _BusinessPanelSkeletonState();
}

class _BusinessPanelSkeletonState extends State<BusinessPanelSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final base = Color.alphaBlend(
      colorScheme.onSurface.withValues(alpha: 0.07),
      colorScheme.surface,
    );
    final highlight = Color.alphaBlend(
      colorScheme.onSurface.withValues(alpha: 0.14),
      colorScheme.surface,
    );

    Widget block(double height, {double? width, double radius = 30}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    final shapes = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: block(30, width: 112, radius: OurnegoRadiusTokens.full),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: block(34, width: 240, radius: 12),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: block(74)),
            const SizedBox(width: 12),
            Expanded(child: block(74)),
          ],
        ),
        const SizedBox(height: 12),
        block(74),
        const SizedBox(height: 18),
        block(56, radius: OurnegoRadiusTokens.button),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: block(132)),
            const SizedBox(width: 12),
            Expanded(child: block(132)),
          ],
        ),
      ],
    );

    return Semantics(
      label: 'Cargando tu negocio',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        child: shapes,
        builder: (context, child) {
          final t = _controller.value;
          return ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [base, highlight, base],
              stops: const [0.2, 0.5, 0.8],
              transform: _SlideGradient(t),
            ).createShader(bounds),
            child: child,
          );
        },
      ),
    );
  }
}

/// Slides a gradient from fully left to fully right of its bounds.
class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.progress);

  final double progress;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * (progress * 2 - 1) * 1.2,
      0,
      0,
    );
  }
}

/// Fades a block in while it rises a little, after a delay of `index` steps so
/// the blocks appear one after another. Plays once, when it is first built;
/// with reduced motion it shows right away.
class BusinessPanelReveal extends StatefulWidget {
  const BusinessPanelReveal({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<BusinessPanelReveal> createState() => _BusinessPanelRevealState();
}

class _BusinessPanelRevealState extends State<BusinessPanelReveal>
    with SingleTickerProviderStateMixin {
  static const _step = Duration(milliseconds: 70);
  static const _duration = Duration(milliseconds: 450);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    Future<void>.delayed(_step * widget.index, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _curve.value) * 18),
          child: child,
        ),
      ),
    );
  }
}
