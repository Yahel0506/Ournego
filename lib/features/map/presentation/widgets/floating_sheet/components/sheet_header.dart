import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/features/business/presentation/widgets/business_trust_marks_widget.dart';

/// Title of the business sheet. The verified mark sits next to the name; the
/// neutral "Nuevo" label shows only while the listing is recent and unverified.
class SheetHeader extends StatelessWidget {
  final String name;
  final bool isExpanded;
  final DateTime? publishedAt;
  final DateTime? verifiedAt;

  const SheetHeader({
    super.key,
    required this.name,
    required this.isExpanded,
    this.publishedAt,
    this.verifiedAt,
  });

  @override
  Widget build(BuildContext context) {
    final title = Text(
      name,
      maxLines: isExpanded ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: OurnegoTextStyles.sheetTitle,
    );
    final verified = verifiedAt != null;
    final isNew = businessIsNew(
      publishedAt: publishedAt,
      verifiedAt: verifiedAt,
    );
    if (!verified && !isNew) return title;
    return Row(
      children: [
        Flexible(child: title),
        if (verified) const BusinessVerifiedMark(),
        if (isNew) ...[const SizedBox(width: 8), const BusinessNewLabel()],
      ],
    );
  }
}
