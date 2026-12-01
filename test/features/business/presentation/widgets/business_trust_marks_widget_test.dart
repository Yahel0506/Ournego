import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/core/theme/ournego_theme.dart';
import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';
import 'package:ournego/features/business/domain/repositories/business_trust_repository.dart';
import 'package:ournego/features/business/presentation/providers/business_providers.dart';
import 'package:ournego/features/business/presentation/widgets/business_trust_marks_widget.dart';
import 'package:ournego/features/business/presentation/widgets/business_verification_progress_card_widget.dart';
import 'package:ournego/features/map/presentation/widgets/floating_sheet/components/sheet_header.dart';

class _FakeTrustRepository implements BusinessTrustRepository {
  _FakeTrustRepository(this.progress);

  final BusinessVerificationProgress progress;

  @override
  Future<Either<Failure, BusinessVerificationProgress>>
  getVerificationProgress({required String businessId}) async =>
      Right(progress);
}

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

  testWidgets('tapping the mark explains it does not prove ownership', (
    tester,
  ) async {
    await _pump(
      tester,
      SheetHeader(name: 'Tacos', isExpanded: true, verifiedAt: DateTime.now()),
    );
    await tester.tap(find.byKey(const Key('businessVerifiedMark')));
    await tester.pumpAndSettle();
    expect(find.textContaining('no acredita'), findsOneWidget);
  });

  test('progress text matches the plan', () {
    expect(
      businessVerificationProgressText(
        const BusinessVerificationProgress(
          confirmations: 3,
          required: 5,
          daysRemaining: 4,
          verified: false,
        ),
      ),
      '3 de 5 confirmaciones · faltan 4 días',
    );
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
            _FakeTrustRepository(progress),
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
    expect(find.text('3 de 5 confirmaciones · faltan 4 días'), findsOneWidget);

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
