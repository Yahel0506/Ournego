import 'package:flutter/material.dart';

import 'package:share_plus/share_plus.dart';
import 'package:go_router/go_router.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/routing/route_names.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_card.dart';
import 'package:ournego/features/business/presentation/widgets/business_trust_marks_widget.dart';

/// Business name (one line, marquee when it does not fit) with the share and
/// "see as a customer" icons on the right.
class BusinessPanelNameRow extends StatelessWidget {
  const BusinessPanelNameRow({
    super.key,
    required this.businessId,
    required this.name,
    this.verified = false,
  });

  final String businessId;
  final String name;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Row(
      children: [
        Expanded(child: BusinessPanelNameMarquee(name: name)),
        if (verified) const BusinessVerifiedMark(),
        _IconAction(
          icon: Icons.ios_share_rounded,
          label: 'Compartir',
          color: color,
          onTap: () =>
              Share.share(negocioDeepLinkUrl(businessId), subject: name),
        ),
        const SizedBox(width: 4),
        // Shifted so the glyph, not the tap area, touches the right margin.
        Transform.translate(
          offset: const Offset(7, 0),
          child: _IconAction(
            icon: Icons.visibility_outlined,
            label: 'Ver como cliente',
            color: color,
            onTap: () => _showAsCustomer(context, businessId),
          ),
        ),
      ],
    );
  }
}

/// Switches to the map tab and, once it is on screen, opens the listing there.
/// Going straight to the listing route would open the sheet while the map is
/// still hidden by the tab switch, and it never shows up.
void _showAsCustomer(BuildContext context, String businessId) {
  final router = GoRouter.of(context);
  router.go(MapRoutes.map);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    router.go(businessDetailsRoute(businessId));
  });
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: BusinessPanelPressScale(
        onTap: onTap,
        semanticLabel: label,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 26, color: color),
        ),
      ),
    );
  }
}

/// One-line name. If it overflows it scrolls left at a constant speed and
/// reappears from the right; otherwise it stays static. The right edge fades
/// out next to the icons.
class BusinessPanelNameMarquee extends StatelessWidget {
  const BusinessPanelNameMarquee({
    super.key,
    required this.name,
    this.style,
    this.alignment = Alignment.centerLeft,
  });

  final String name;

  /// Defaults to the display style in the primary text color.
  final TextStyle? style;

  /// Where the name sits when it fits (it only scrolls when it does not).
  final Alignment alignment;

  static const double _gap = 48;
  static const double _speed = 40; // px per second
  static const double _fade = 32;

  @override
  Widget build(BuildContext context) {
    final style =
        this.style ??
        OurnegoTextStyles.display.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: name, style: style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final textWidth = painter.width;
        final height = painter.height;
        final available = constraints.maxWidth;
        final overflows = textWidth > available;

        Widget text(Key? key) => Text(
          name,
          key: key,
          style: style,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
        );

        if (!overflows) {
          return SizedBox(
            height: height,
            child: Align(alignment: alignment, child: text(null)),
          );
        }

        Widget faded(Widget child) => ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: const [Colors.black, Colors.black, Colors.transparent],
            stops: [
              0,
              ((bounds.width - _fade) / bounds.width).clamp(0.0, 1.0),
              1,
            ],
          ).createShader(bounds),
          child: child,
        );

        if (reduceMotion) {
          return Semantics(
            label: name,
            excludeSemantics: true,
            child: SizedBox(
              height: height,
              child: faded(
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: text(null),
                  ),
                ),
              ),
            ),
          );
        }

        return Semantics(
          label: name,
          excludeSemantics: true,
          child: SizedBox(
            height: height,
            child: faded(
              ClipRect(
                child: _Scroller(
                  key: ValueKey('$name|$textWidth'),
                  period: Duration(
                    microseconds: ((textWidth + _gap) / _speed * 1000000)
                        .round(),
                  ),
                  distance: textWidth + _gap,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      text(null),
                      const SizedBox(width: _gap),
                      ExcludeSemantics(child: text(null)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Scroller extends StatefulWidget {
  const _Scroller({
    super.key,
    required this.period,
    required this.distance,
    required this.child,
  });

  final Duration period;
  final double distance;
  final Widget child;

  @override
  State<_Scroller> createState() => _ScrollerState();
}

class _ScrollerState extends State<_Scroller>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OverflowBox(
      alignment: Alignment.centerLeft,
      minWidth: 0,
      maxWidth: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: Offset(-_controller.value * widget.distance, 0),
          child: child,
        ),
      ),
    );
  }
}
