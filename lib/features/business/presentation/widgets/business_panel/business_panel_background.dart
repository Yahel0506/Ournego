import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:ournego/core/theme/tokens/ournego_color_tokens.dart';

/// Blurred storefront photo that melts into the scaffold color, plus two
/// drifting glows behind the content.
class BusinessPanelBackground extends StatefulWidget {
  const BusinessPanelBackground({super.key, this.photoUrl});

  final String? photoUrl;

  @override
  State<BusinessPanelBackground> createState() =>
      _BusinessPanelBackgroundState();
}

class _BusinessPanelBackgroundState extends State<BusinessPanelBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scaffold = theme.scaffoldBackgroundColor;
    final width = MediaQuery.sizeOf(context).width;
    final url = widget.photoUrl;

    final glowA = isDark
        ? OurnegoColorTokens.mentaOscuro.withValues(alpha: 0.24)
        : OurnegoColorTokens.aguamarina.withValues(alpha: 0.32);
    final glowB = OurnegoColorTokens.azulCielo.withValues(
      alpha: isDark ? 0.14 : 0.20,
    );

    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            SizedBox(
              width: width,
              height: 360,
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: -24,
                      top: -24,
                      width: width + 48,
                      height: 408,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: (url == null || url.isEmpty)
                            ? ColoredBox(color: theme.colorScheme.surface)
                            : Image.network(
                                url,
                                fit: BoxFit.cover,
                                alignment: const Alignment(0.2, 0),
                                errorBuilder: (_, _, _) => ColoredBox(
                                  color: theme.colorScheme.surface,
                                ),
                              ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, 0.40, 0.92, 1],
                          colors: [
                            scaffold.withValues(alpha: isDark ? 0.40 : 0.35),
                            scaffold.withValues(alpha: isDark ? 0.60 : 0.50),
                            scaffold,
                            scaffold,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Glows are drawn after the photo so no seam is left.
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: CurvedAnimation(
                  parent: _drift,
                  curve: Curves.easeInOut,
                ),
                builder: (context, _) {
                  final t = Curves.easeInOut.transform(_drift.value);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _glow(-90, 470, 300, glowA, t),
                      _glow(230, 600, 260, glowB, t),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow(double x, double y, double size, Color color, double t) {
    return Positioned(
      left: x + 22 * t,
      top: y - 16 * t,
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
