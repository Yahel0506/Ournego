import 'package:flutter/material.dart';

import 'package:flutter_svg/flutter_svg.dart';

/// Custom filled icons of the business panel (24x24 viewBox).
enum BusinessPanelIconShape { hand, store }

class BusinessPanelIcon extends StatelessWidget {
  const BusinessPanelIcon({
    super.key,
    required this.shape,
    required this.color,
    this.size = 28,
  });

  final BusinessPanelIconShape shape;
  final Color color;
  final double size;

  static const _hand =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M9.5 2.5a1.8 1.8 0 0 1 1.8 1.8v6.1l.9-.2a1.6 1.6 0 0 1 1.9 1l.3 0a1.6 1.6 0 0 1 1.9 1.1h.1a1.6 1.6 0 0 1 2 1.5v3.5c0 3.3-2.3 5.6-5.4 5.6h-1.5c-1.6 0-2.7-.7-3.6-1.9l-3.4-4.6a1.6 1.6 0 0 1 2.4-2l1.6 1.7V4.3a1.8 1.8 0 0 1 1.8-1.8z"/></svg>';
  static const _store =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3.5 9.2 5 4.6Q5.3 3.5 6.4 3.5H17.6Q18.7 3.5 19 4.6L20.5 9.2a2.83 2.83 0 0 1-5.67 0 2.83 2.83 0 0 1-5.66 0 2.83 2.83 0 0 1-5.67 0z"/><path fill-rule="evenodd" d="M5 13.4a4.4 4.4 0 0 0 2.7.3 4.4 4.4 0 0 0 4.3-.3 4.4 4.4 0 0 0 4.3.3 4.4 4.4 0 0 0 2.7-.3V18.5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2zM9.5 20.5v-4.3a1 1 0 0 1 1-1h3a1 1 0 0 1 1 1v4.3z"/></svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      shape == BusinessPanelIconShape.hand ? _hand : _store,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
