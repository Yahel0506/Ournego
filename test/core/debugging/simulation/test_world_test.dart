import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/debugging/simulation/debug_simulation.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_controller.dart';
import 'package:ournego/core/debugging/simulation/debug_simulation_providers.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world_section.dart';
import 'package:ournego/features/business/domain/entities/business_confirmation_answer.dart';
import 'package:ournego/features/business/domain/entities/business_report_reason.dart';
import 'package:ournego/features/business/domain/entities/business_review_status.dart';
import 'package:ournego/features/moderation/domain/entities/report_case.dart';
import 'package:ournego/features/moderation/domain/entities/review_decision.dart';

const _n1 = 'debug-neighbor-1';
const _r1 = 'debug-reviewer-1';

TestBusiness _b(TestWorld w, int n) => w.byId('debug-biz-$n')!;

void main() {
  group('TestWorld initial state', () {
    test('has five fake listings, one per scenario', () {
      final w = TestWorld();
      expect(w.businesses, hasLength(5));
      expect(w.publicBusinesses().map((b) => b.id), [
        'debug-biz-1',
        'debug-biz-2',
        'debug-biz-3',
        'debug-biz-5',
      ]);
      expect(_b(w, 1).verifiedAt, isNull); // new
      expect(_b(w, 2).verifiedAt, isNull); // 4 of 5
      expect(_b(w, 3).verifiedAt, isNotNull); // verified
      expect(_b(w, 4).status, BusinessReviewStatus.underReview); // hidden
      expect(_b(w, 5).paused, isTrue); // ring
      expect(_b(w, 5).verifiedAt, isNull);
    });

    test('ids are recognised and never collide with real flag ids', () {
      expect(isTestId('debug-biz-1'), isTrue);
      expect(isTestId('1b2c3d'), isFalse);
      expect(isTestId(null), isFalse);
      final w = TestWorld();
      expect(_b(w, 5).flags.single.id, greaterThanOrEqualTo(firstFlagId));
    });

    test('persona user ids', () {
      expect(testPersonaUserId(const DebugSimulation()), isNull);
      expect(
        testPersonaUserId(
          const DebugSimulation(
            persona: TestPersona.owner,
            ownerBusinessId: 'debug-biz-3',
          ),
        ),
        testOwnerIdOf('debug-biz-3'),
      );
      expect(
        testPersonaUserId(const DebugSimulation(persona: TestPersona.reviewer)),
        'debug-reviewer-1',
      );
    });
  });

  group('verification', () {
    test('the fifth confirmation grants the mark and logs it', () {
      final w = TestWorld();
      w.submitAnswer(_n1, 'debug-biz-2', BusinessConfirmationAnswer.yes);
      expect(_b(w, 2).verifiedAt, isNotNull);
      expect(_b(w, 2).log.first.reason, 'verified');
    });

    test('the first answer wins', () {
      final w = TestWorld();
      w.submitAnswer(_n1, 'debug-biz-1', BusinessConfirmationAnswer.unsure);
      final stored = w.submitAnswer(
        _n1,
        'debug-biz-1',
        BusinessConfirmationAnswer.yes,
      );
      expect(stored, BusinessConfirmationAnswer.unsure);
      expect(w.yesCount(_b(w, 1)), 0);
    });

    test('a young listing waits for the window, then gets the mark', () {
      final w = TestWorld();
      for (var i = 0; i < 5; i++) {
        w.addOtherAnswer('debug-biz-1', BusinessConfirmationAnswer.yes);
      }
      expect(_b(w, 1).verifiedAt, isNull);
      expect(w.progress('debug-biz-1').daysRemaining, greaterThan(0));
      w.advanceDays(7);
      expect(_b(w, 1).verifiedAt, isNotNull);
      expect(w.progress('debug-biz-1').daysRemaining, 0);
    });

    test('an open report revokes the mark', () {
      final w = TestWorld();
      w.addOtherReport('debug-biz-3', BusinessReportReason.closed);
      expect(_b(w, 3).verifiedAt, isNull);
      expect(_b(w, 3).log.first.reason, 'verification_revoked');
    });

    test('three distinct inappropriate reports hide the listing', () {
      final w = TestWorld();
      for (var i = 0; i < 3; i++) {
        w.addOtherReport('debug-biz-3', BusinessReportReason.inappropriate);
      }
      expect(_b(w, 3).status, BusinessReviewStatus.underReview);
      expect(
        w.publicBusinesses().map((b) => b.id),
        isNot(contains('debug-biz-3')),
      );
    });

    test('the neighbour reports once per listing', () {
      final w = TestWorld();
      w.submitReport(_n1, 'debug-biz-1', BusinessReportReason.closed, null);
      w.submitReport(_n1, 'debug-biz-1', BusinessReportReason.closed, null);
      expect(w.openReports(_b(w, 1)), 1);
      expect(w.openReportSummary('debug-biz-1'), {
        BusinessReportReason.closed: 1,
      });
    });
  });

  group('moderation', () {
    test(
      'appeal works while hidden or with open reports on a published one',
      () {
        final w = TestWorld();
        expect(w.appeal('debug-biz-1'), isFalse);
        w.addOtherReport('debug-biz-2', BusinessReportReason.closed);
        expect(w.appeal('debug-biz-2'), isTrue);
        expect(w.reportCases().first.businessId, 'debug-biz-2');
        w.resolveReports(_r1, 'debug-biz-2', ReportCaseDecision.dismiss, null);
        expect(_b(w, 2).appealRequestedAt, isNull);
        expect(w.appeal('debug-biz-4'), isTrue);
        expect(w.reportCases().first.businessId, 'debug-biz-4');
        expect(w.reportCases().first.isAppeal, isTrue);
      },
    );

    test('dismiss restores a hidden listing and clears the appeal', () {
      final w = TestWorld();
      w.appeal('debug-biz-4');
      w.resolveReports(_r1, 'debug-biz-4', ReportCaseDecision.dismiss, null);
      expect(_b(w, 4).status, BusinessReviewStatus.approved);
      expect(_b(w, 4).appealRequestedAt, isNull);
      expect(w.openReports(_b(w, 4)), 0);
    });

    test('uphold withdraws the listing with its reason', () {
      final w = TestWorld();
      w.resolveReports(_r1, 'debug-biz-4', ReportCaseDecision.uphold, 'Cerró');
      expect(_b(w, 4).status, BusinessReviewStatus.withdrawn);
      expect(_b(w, 4).rejectionReason, 'Cerró');
    });

    test('releasing the flag lets the mark be granted', () {
      final w = TestWorld();
      final flag = _b(w, 5).flags.single;
      w.resolveFlag(_r1, flag.id, release: true);
      expect(_b(w, 5).paused, isFalse);
      expect(_b(w, 5).verifiedAt, isNotNull);
    });

    test('keeping the flag keeps the pause', () {
      final w = TestWorld();
      w.resolveFlag(_r1, _b(w, 5).flags.single.id, release: false);
      expect(_b(w, 5).paused, isTrue);
      expect(_b(w, 5).verifiedAt, isNull);
    });

    test('a withdrawn listing can ask for review and be approved', () {
      final w = TestWorld();
      w.resolveReports(_r1, 'debug-biz-4', ReportCaseDecision.uphold, 'Cerró');
      expect(w.submitForReview('debug-biz-4'), isTrue);
      expect(w.listings(BusinessReviewStatus.pending), hasLength(1));
      expect(
        w.decide(_r1, 'debug-biz-4', ReviewDecision.approve, null),
        isTrue,
      );
      expect(_b(w, 4).status, BusinessReviewStatus.approved);
      // A stale decision fails.
      expect(
        w.decide(_r1, 'debug-biz-4', ReviewDecision.approve, null),
        isFalse,
      );
    });

    test('reset returns to the initial scenarios', () {
      final w = TestWorld();
      w.resolveReports(_r1, 'debug-biz-4', ReportCaseDecision.uphold, 'x');
      w.reset();
      expect(_b(w, 4).status, BusinessReviewStatus.underReview);
    });
  });

  group('test world screens', () {
    Future<DebugSimulationController> pump(WidgetTester tester) async {
      final controller = DebugSimulationController();
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            debugSimulationControllerProvider.overrideWithValue(controller),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [TestAccountsSection(), TestBusinessesSection()],
                ),
              ),
            ),
          ),
        ),
      );
      return controller;
    }

    testWidgets('picking an account turns the fake businesses on', (
      tester,
    ) async {
      final controller = await pump(tester);
      expect(controller.value.showTestBusinesses, isFalse);
      await tester.tap(find.byKey(const ValueKey('debugPersona-neighbor')));
      await tester.pump();
      expect(controller.value.persona, TestPersona.neighbor);
      expect(controller.value.showTestBusinesses, isTrue);
    });

    testWidgets('neighbour and administrator accounts are chosen by number', (
      tester,
    ) async {
      final controller = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('debugPersona-neighbor')));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        expect(
          find.byKey(ValueKey('debugAccount-neighbor-$i')),
          findsOneWidget,
        );
      }
      await tester.tap(find.byKey(const ValueKey('debugAccount-neighbor-3')));
      await tester.pump();
      expect(controller.value.accountIndex, 3);
      await tester.tap(find.byKey(const ValueKey('debugPersona-reviewer')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('debugAccount-reviewer-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('debugAccount-reviewer-2')),
        findsNothing,
      );
    });

    testWidgets('the owner account chooses one of the five listings', (
      tester,
    ) async {
      final controller = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('debugPersona-owner')));
      await tester.pump();
      expect(controller.value.ownerBusinessId, 'debug-biz-1');
      for (var n = 1; n <= 5; n++) {
        expect(
          find.byKey(ValueKey('debugOwnerBusiness-debug-biz-$n')),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.byKey(const ValueKey('debugOwnerBusiness-debug-biz-4')),
      );
      await tester.pump();
      expect(controller.value.ownerBusinessId, 'debug-biz-4');
    });

    testWidgets('the toggle shows or hides the fake businesses', (
      tester,
    ) async {
      final controller = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('debugShowTestBusinesses')));
      await tester.pump();
      expect(controller.value.showTestBusinesses, isTrue);
      await tester.tap(find.byKey(const ValueKey('debugShowTestBusinesses')));
      await tester.pump();
      expect(controller.value.showTestBusinesses, isFalse);
    });

    testWidgets('world actions change the listing', (tester) async {
      await pump(tester);
      final world = ProviderScope.containerOf(
        tester.element(find.byType(TestBusinessesSection)),
      ).read(testWorldProvider);
      await tester.tap(find.byKey(const ValueKey('debugAddYes-debug-biz-2')));
      await tester.pump();
      expect(world.byId('debug-biz-2')!.verifiedAt, isNotNull);
    });
  });

  group('several accounts', () {
    test('five neighbours and two administrators have distinct ids', () {
      String id(TestPersona p, int i) =>
          testPersonaUserId(DebugSimulation(persona: p, accountIndex: i))!;
      expect({
        for (var i = 0; i < 5; i++) id(TestPersona.neighbor, i),
      }, hasLength(5));
      expect({
        for (var i = 0; i < 2; i++) id(TestPersona.reviewer, i),
      }, hasLength(2));
      // Out of range indexes stay inside the available accounts.
      expect(id(TestPersona.neighbor, 99), 'debug-neighbor-5');
      expect(testProfileName('debug-neighbor-3'), 'Vecino 3');
      expect(testProfileName('debug-reviewer-2'), 'Administrador 2');
    });

    test('each neighbour answers once and the answers add up', () {
      final w = TestWorld();
      for (var i = 1; i <= 5; i++) {
        w.submitAnswer(
          'debug-neighbor-$i',
          'debug-biz-1',
          BusinessConfirmationAnswer.yes,
        );
      }
      expect(w.yesCount(_b(w, 1)), 5);
      expect(
        w.myAnswer('debug-neighbor-2', 'debug-biz-1'),
        BusinessConfirmationAnswer.yes,
      );
      expect(w.myAnswer('debug-neighbor-2', 'debug-biz-2'), isNull);
      w.advanceDays(7);
      expect(_b(w, 1).verifiedAt, isNotNull);
    });

    test('three different neighbours reporting hide a listing', () {
      final w = TestWorld();
      for (var i = 1; i <= 3; i++) {
        w.submitReport(
          'debug-neighbor-$i',
          'debug-biz-3',
          BusinessReportReason.inappropriate,
          null,
        );
      }
      expect(_b(w, 3).status, BusinessReviewStatus.underReview);
      // The same account cannot report twice.
      final w2 = TestWorld();
      for (var i = 0; i < 3; i++) {
        w2.submitReport(
          _n1,
          'debug-biz-3',
          BusinessReportReason.inappropriate,
          null,
        );
      }
      expect(w2.openReports(_b(w2, 3)), 1);
    });

    test('owners and administrators can report other listings too', () {
      final w = TestWorld();
      w.submitReport(
        testOwnerIdOf('debug-biz-1'),
        'debug-biz-2',
        BusinessReportReason.closed,
        null,
      );
      w.submitReport(
        'debug-reviewer-2',
        'debug-biz-2',
        BusinessReportReason.closed,
        null,
      );
      expect(w.openReports(_b(w, 2)), 2);
    });

    test('favourites belong to each account', () {
      final w = TestWorld();
      w.setFavorite(_n1, 'debug-biz-1', true);
      expect(w.isFavorite(_n1, 'debug-biz-1'), isTrue);
      expect(w.isFavorite('debug-neighbor-2', 'debug-biz-1'), isFalse);
      expect(w.favoriteCount('debug-biz-1'), 1);
    });
  });

  test('DebugSimulation keeps the persona through JSON', () {
    const simulation = DebugSimulation(
      persona: TestPersona.owner,
      ownerBusinessId: 'debug-biz-2',
      showTestBusinesses: true,
    );
    final copy = DebugSimulation.fromJson(simulation.toJson());
    expect(copy.persona, TestPersona.owner);
    expect(copy.ownerBusinessId, 'debug-biz-2');
    expect(copy.showTestBusinesses, isTrue);
    expect(copy.isActive, isTrue);
  });
}
