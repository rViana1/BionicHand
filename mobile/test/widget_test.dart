import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('exposes diagnostics and profiles from More', (tester) async {
    await tester.pumpWidget(const MobileApp());
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diagnóstico'));
    await tester.pumpAndSettle();
    expect(find.text('Servomotores'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfis e acessibilidade'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil da sessão'), findsOneWidget);
  });
  testWidgets('shows the disconnected hand overview on launch', (tester) async {
    await tester.pumpWidget(const MobileApp());

    expect(find.text('Sem ligação'), findsOneWidget);
    expect(find.text('Mão aberta'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Configurar ligação'), 200);
    expect(find.text('Configurar ligação'), findsOneWidget);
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

  testWidgets('opens connection settings from the primary action', (
    tester,
  ) async {
    await tester.pumpWidget(const MobileApp());

    final connectionButton = find.widgetWithText(
      FilledButton,
      'Configurar ligação',
    );
    await tester.scrollUntilVisible(find.text('Configurar ligação'), 200);
    await tester.pumpAndSettle();
    await tester.tap(connectionButton);
    await tester.pumpAndSettle();

    expect(find.text('Ligação à ponte'), findsOneWidget);
  });
}
