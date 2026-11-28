import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/theme/ournego_theme.dart';
import 'package:ournego/features/business/presentation/widgets/business_panel/business_panel_gallery.dart';

void main() {
  const images = ['a.png', 'b.png', 'c.png'];

  Future<_Calls> pump(WidgetTester tester) async {
    final calls = _Calls();
    await tester.pumpWidget(
      MaterialApp(
        theme: OurnegoTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: BusinessPanelGallery(
              images: images,
              onAddImage: () {},
              onDeleteImage: calls.deleted.add,
              onMakePrimary: calls.primary.add,
              onReorder: calls.orders.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return calls;
  }

  final menus = find.byIcon(Icons.more_vert_rounded);

  testWidgets('every photo has a menu button', (tester) async {
    await pump(tester);
    expect(menus, findsNWidgets(3));
  });

  testWidgets('the main photo only offers delete', (tester) async {
    await pump(tester);
    await tester.tap(menus.at(0));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar'), findsOneWidget);
    expect(find.text('Hacer principal'), findsNothing);
  });

  testWidgets('another photo can become the main one', (tester) async {
    final calls = await pump(tester);
    await tester.tap(menus.at(1));
    await tester.pumpAndSettle();
    expect(find.text('Hacer principal'), findsOneWidget);
    expect(find.text('Eliminar'), findsOneWidget);

    await tester.tap(find.text('Hacer principal'));
    await tester.pumpAndSettle();

    expect(calls.primary, ['b.png']);
    // It moves to the first place right away.
    expect(find.text('Principal'), findsOneWidget);
  });

  testWidgets('delete is offered in red and reports the photo', (tester) async {
    final calls = await pump(tester);
    await tester.tap(menus.at(2));
    await tester.pumpAndSettle();

    final label = tester.widget<Text>(find.text('Eliminar'));
    expect(label.style?.color, OurnegoTheme.light.colorScheme.error);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(calls.deleted, ['c.png']);
  });

  testWidgets('holding and dragging reorders but never before the main', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = await pump(tester);

    // Drag the last photo to the left, far past the main one.
    final last = tester.getCenter(find.byType(Image).at(2));
    final gesture = await tester.startGesture(last);
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.moveBy(const Offset(-500, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls.orders, isNotEmpty);
    expect(calls.orders.last.first, 'a.png');
  });

  testWidgets('the main photo cannot be dragged', (tester) async {
    final calls = await pump(tester);

    final first = tester.getCenter(find.byType(Image).at(0));
    final gesture = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.moveBy(const Offset(300, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls.orders, isEmpty);
  });
}

class _Calls {
  final deleted = <String>[];
  final primary = <String>[];
  final orders = <List<String>>[];
}
