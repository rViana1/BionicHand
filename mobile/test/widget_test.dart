import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('shows the connected hand overview on launch', (tester) async {
    await tester.pumpWidget(const MobileApp());

    expect(find.text('Ligação confirmada'), findsOneWidget);
    expect(find.text('Mão aberta'), findsOneWidget);
    expect(find.text('Abrir controlo em direto'), findsOneWidget);
  });

  testWidgets('opens the control area from the bottom navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const MobileApp());

    await tester.tap(find.text('Controlo'));
    await tester.pumpAndSettle();

    expect(find.text('Controlo em direto'), findsOneWidget);
  });

  testWidgets('uses a compact bottom navigation bar', (tester) async {
    await tester.pumpWidget(const MobileApp());

    expect(tester.getSize(find.byType(NavigationBar)).height, 64);
  });

  testWidgets('opens the control area from the primary action', (tester) async {
    await tester.pumpWidget(const MobileApp());

    final controlButton = find.widgetWithText(
      FilledButton,
      'Abrir controlo em direto',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(controlButton);
    await tester.pumpAndSettle();

    expect(find.text('Controlo em direto'), findsOneWidget);
  });
}
