import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/theme/ournego_theme.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/business/domain/entities/owned_business_profile.dart';
import 'package:ournego/features/business/presentation/widgets/business_open_reports_notice_widget.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_review_status_card.dart';

OwnedBusinessProfile _hidden({DateTime? appealRequestedAt}) {
  return OwnedBusinessProfile(
    id: 'b1',
    name: 'Cafetería',
    description: '',
    category: 0,
    address: 'Calle 1',
    phoneNumber: null,
    latitude: 0,
    longitude: 0,
    images: const [],
    hours: const [],
    reviewStatus: BusinessReviewStatus.underReview,
    appealRequestedAt: appealRequestedAt,
  );
}

Future<void> _pump(WidgetTester tester, Widget child) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: OurnegoTheme.light,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  testWidgets('a hidden listing shows the reasons and asks for a review', (
    tester,
  ) async {
    var appeals = 0;
    await _pump(
      tester,
      BusinessPanelReviewStatusCard(
        ownedBusiness: _hidden(),
        onRequestReview: null,
        onAppeal: () => appeals++,
        reportReasons: const [BusinessReportReason.noExists],
      ),
    );

    expect(find.text('Motivo: No existe / es falso'), findsOneWidget);
    await tester.tap(find.byKey(const Key('appealReviewButton')));
    expect(appeals, 1);
  });

  testWidgets('after the appeal the button is replaced by its status', (
    tester,
  ) async {
    await _pump(
      tester,
      BusinessPanelReviewStatusCard(
        ownedBusiness: _hidden(appealRequestedAt: DateTime(2026, 11, 30)),
        onRequestReview: null,
        onAppeal: () {},
      ),
    );

    expect(find.byKey(const Key('appealReviewButton')), findsNothing);
    expect(find.byKey(const Key('appealRequestedMessage')), findsOneWidget);
  });

  testWidgets('open reports are shown to the owner as counts only', (
    tester,
  ) async {
    await _pump(
      tester,
      const BusinessOpenReportsNotice(
        summary: {
          BusinessReportReason.closed: 2,
          BusinessReportReason.duplicate: 1,
        },
      ),
    );
    expect(
      find.text('Cerró definitivamente (2) · Duplicado (1)'),
      findsOneWidget,
    );

    await _pump(tester, const BusinessOpenReportsNotice(summary: {}));
    expect(find.byKey(const Key('openReportsTitle')), findsNothing);
  });

  testWidgets('open reports on a published listing offer to ask for a review', (
    tester,
  ) async {
    var appeals = 0;
    await _pump(
      tester,
      BusinessOpenReportsNotice(
        summary: const {BusinessReportReason.closed: 1},
        onAppeal: () => appeals++,
      ),
    );
    await tester.tap(find.byKey(const Key('appealReviewButton')));
    expect(appeals, 1);

    await _pump(
      tester,
      BusinessOpenReportsNotice(
        summary: const {BusinessReportReason.closed: 1},
        appealRequestedAt: DateTime(2026, 11, 30),
      ),
    );
    expect(find.byKey(const Key('appealReviewButton')), findsNothing);
    expect(find.byKey(const Key('appealRequestedMessage')), findsOneWidget);
  });
}
