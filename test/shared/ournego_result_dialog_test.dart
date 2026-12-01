import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/shared/widgets/ournego_result_dialog.dart';

void main() {
  for (final kind in OurnegoResultKind.values) {
    testWidgets('shows the ${kind.name} mark, text and action', (tester) async {
      var pressed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OurnegoResultDialog(
              kind: kind,
              title: 'Titulo',
              message: 'Mensaje',
              actionLabel: 'Listo',
              actionKey: const ValueKey('action'),
              onAction: () => pressed = true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(ValueKey('result-mark-${kind.name}')), findsOneWidget);
      expect(find.text('Titulo'), findsOneWidget);
      expect(find.text('Mensaje'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('action')));
      expect(pressed, isTrue);
    });
  }
}
