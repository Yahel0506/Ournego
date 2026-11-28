import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_colors.dart';
import 'package:ournego/shared/widgets/animated_background.dart';

/// One unified backdrop for the whole scrollable surface: the app's animated
/// background fills it and the storefront photo sits on top at the start.
/// Meant to live inside the scrolled content so both move together.
///
/// The photo The photo
/// is blurred progressively: always a little, more toward the bottom, and it
/// fades out into the animated background without a cut line.
class BusinessPanelBackground extends StatelessWidget {
  const BusinessPanelBackground({super.key, this.photoUrl});

  final String? photoUrl;

  /// Bigger blobs for screens without a photo (the edit screen).
  static const List<AnimatedBackgroundBlob> largeBlobs = [
    AnimatedBackgroundBlob(
      color: OurnegoColors.aguamarina,
      width: 340,
      height: 340,
      opacity: 0.2,
    ),
    AnimatedBackgroundBlob(
      color: OurnegoColors.azulCielo,
      width: 380,
      height: 380,
      opacity: 0.14,
    ),
    AnimatedBackgroundBlob(
      color: OurnegoColors.verdeCastleton,
      width: 300,
      height: 300,
      opacity: 0.06,
    ),
  ];

  static const double _photoHeight = 560;
  static const double _bleed = 24;

  /// Smaller and fainter than the default blobs so they do not compete with
  /// the content.
  static const List<AnimatedBackgroundBlob> blobs = [
    AnimatedBackgroundBlob(
      color: OurnegoColors.aguamarina,
      width: 180,
      height: 180,
      opacity: 0.16,
    ),
    AnimatedBackgroundBlob(
      color: OurnegoColors.azulCielo,
      width: 200,
      height: 200,
      opacity: 0.10,
    ),
    AnimatedBackgroundBlob(
      color: OurnegoColors.verdeCastleton,
      width: 150,
      height: 150,
      opacity: 0.04,
    ),
  ];

  /// Blur layers: sigma and where (0..1 of the height) its mask goes from
  /// transparent to opaque. The base layer is always visible, so the photo is
  /// never sharp.
  static const double _baseSigma = 3;
  static const List<(double sigma, double from, double to)> _layers = [
    (6, 0.15, 0.40),
    (10, 0.35, 0.60),
    (16, 0.55, 0.80),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scaffold = theme.scaffoldBackgroundColor;
    final width = MediaQuery.sizeOf(context).width;
    final url = photoUrl;

    Widget photo(double sigma) => ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.clamp,
      ),
      child: (url == null || url.isEmpty)
          ? ColoredBox(color: theme.colorScheme.surface)
          : Image.network(
              url,
              fit: BoxFit.cover,
              alignment: const Alignment(0.2, 0),
              // The photo fades in once it has loaded.
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                return AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOut,
                  child: child,
                );
              },
              errorBuilder: (_, _, _) =>
                  ColoredBox(color: theme.colorScheme.surface),
            ),
    );

    Widget masked(Widget child, double from, double to) => ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Colors.transparent, Colors.black],
        stops: [from, to],
      ).createShader(bounds),
      child: child,
    );

    final blurred = SizedBox(
      width: width + _bleed * 2,
      height: _photoHeight + _bleed * 2,
      child: Stack(
        fit: StackFit.expand,
        children: [
          photo(_baseSigma),
          for (final (sigma, from, to) in _layers)
            masked(photo(sigma), from, to),
        ],
      ),
    );

    return IgnorePointer(
      child: Stack(
        children: [
          // Below the photo: its backdrop blur only softens the blobs.
          const Positioned.fill(
            child: RepaintBoundary(child: AnimatedBackground(blobs: blobs)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: _photoHeight,
            child: RepaintBoundary(
              child: ClipRect(
                // Fades the whole photo out, from the business name down, so
                // the animated background shows through.
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black,
                      Colors.black,
                      Color(0x80000000),
                      Colors.transparent,
                    ],
                    stops: [0, 0.42, 0.7, 1],
                  ).createShader(bounds),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(left: -_bleed, top: -_bleed, child: blurred),
                      // Tint toward the scaffold so the text stays legible.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              scaffold.withValues(alpha: isDark ? 0.40 : 0.35),
                              scaffold.withValues(alpha: isDark ? 0.65 : 0.55),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
