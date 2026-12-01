import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/theme/ournego_theme.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_trust_marks_widget.dart';
import 'package:ournego/features/business/presentation/widgets/business_verification_progress_card_widget.dart';
import 'package:ournego/features/map/presentation/widgets/floating_sheet/components/sheet_header.dart';

import '../../../../fakes/fake_business_trust_repository.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  List overrides = const [],
}) {
  return tester.pumpWidget(
    ProviderScope(
      // ignore: argument_type_not_assignable
      overrides: List.of(overrides.cast()),
      child: MaterialApp(
        theme: OurnegoTheme.light,
        home: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  final now = DateTime(2026, 12, 1);

  group('businessIsNew', () {
    test('is true for a recent unverified listing', () {
      expect(
        businessIsNew(
          publishedAt: now.subtract(const Duration(days: 13)),
          verifiedAt: null,
          now: now,
        ),
        isTrue,
      );
    });

    test('is false after 14 days, when verified or without a date', () {
      expect(
        businessIsNew(
          publishedAt: now.subtract(const Duration(days: 14)),
          verifiedAt: null,
          now: now,
        ),
        isFalse,
      );
      expect(
        businessIsNew(
          publishedAt: now.subtract(const Duration(days: 2)),
          verifiedAt: now,
          now: now,
        ),
        isFalse,
      );
      expect(
        businessIsNew(publishedAt: null, verifiedAt: null, now: now),
        isFalse,
      );
    });
  });

  testWidgets('SheetHeader shows the mark with its accessible text', (
    tester,
  ) async {
    await _pump(
      tester,
      SheetHeader(name: 'Tacos', isExpanded: true, verifiedAt: DateTime.now()),
    );
    expect(find.byKey(const Key('businessVerifiedMark')), findsOneWidget);
    expect(find.byKey(const Key('businessNewLabel')), findsNothing);
    expect(
      find.bySemanticsLabel('Negocio confirmado por la comunidad'),
      findsOneWidget,
    );
  });

  testWidgets('SheetHeader shows "Nuevo" only while recent and unverified', (
    tester,
  ) async {
    await _pump(
      tester,
      SheetHeader(
        name: 'Tacos',
        isExpanded: true,
        publishedAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    );
    expect(find.byKey(const Key('businessNewLabel')), findsOneWidget);
    expect(find.byKey(const Key('businessVerifiedMark')), findsNothing);

    await _pump(
      tester,
      SheetHeader(
        name: 'Tacos',
        isExpanded: true,
        publishedAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    );
    expect(find.byKey(const Key('businessNewLabel')), findsNothing);
  });

  testWidgets(
    'tapping the mark shows the short explanation and closes with Entendido',
    (tester) async {
      await _pump(
        tester,
        SheetHeader(
          name: 'Tacos',
          isExpanded: true,
          verifiedAt: DateTime.now(),
        ),
      );
      await tester.tap(find.byKey(const Key('businessVerifiedMark')));
      await tester.pumpAndSettle();
      // Badge to the left of the title and one short sentence, nothing else.
      expect(find.text('Negocio verificado'), findsOneWidget);
      expect(
        find.text(
          'La existencia de este negocio ha sido confirmada por varias '
          'personas de la comunidad.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('businessVerifiedMark')), findsNWidgets(2));
      final badge = tester.getCenter(
        find.byKey(const Key('businessVerifiedMark')).last,
      );
      final title = tester.getCenter(
        find.byKey(const Key('verifiedHelpTitle')),
      );
      expect(badge.dx, lessThan(title.dx));
      await tester.tap(find.byKey(const Key('verifiedHelpButton')));
      await tester.pumpAndSettle();
      expect(find.text('Negocio verificado'), findsNothing);
    },
  );

  test('progress texts match the plan', () {
    const progress = BusinessVerificationProgress(
      confirmations: 3,
      required: 5,
      daysRemaining: 4,
      windowDays: 7,
      verified: false,
    );
    expect(businessConfirmationsText(progress), '3 de 5 confirmaciones');
    expect(businessDaysText(progress), '3 de 7 días');
  });

  testWidgets('progress card shows aggregates and hides once verified', (
    tester,
  ) async {
    Future<void> pumpCard(BusinessVerificationProgress progress) {
      return _pump(
        tester,
        const BusinessVerificationProgressCard(businessId: 'b1'),
        overrides: [
          businessTrustRepositoryProvider.overrideWithValue(
            FakeBusinessTrustRepository(progress),
          ),
          ownedBusinessProvider.overrideWith((ref) async => null),
        ],
      );
    }

    await pumpCard(
      const BusinessVerificationProgress(
        confirmations: 3,
        required: 5,
        daysRemaining: 4,
        verified: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 de 5 confirmaciones'), findsOneWidget);
    // The days get their own bar in the same card, like the confirmations.
    expect(find.byKey(const Key('verificationDaysBar')), findsOneWidget);
    expect(find.text('3 de 7 días'), findsOneWidget);

    // Without days left there is only the confirmations bar.
    await tester.pumpWidget(const SizedBox());
    await pumpCard(
      const BusinessVerificationProgress(
        confirmations: 2,
        required: 5,
        daysRemaining: 0,
        verified: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('verificationProgressBar')), findsOneWidget);
    expect(find.byKey(const Key('verificationDaysBar')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pumpCard(
      const BusinessVerificationProgress(
        confirmations: 5,
        required: 5,
        daysRemaining: 0,
        verified: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('verificationProgressText')), findsNothing);
  });
}
