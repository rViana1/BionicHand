import 'package:flutter_test/flutter_test.dart';

import 'package:bridge/main.dart';

void main() {
  testWidgets('shows the connection centre dashboard', (tester) async {
    await tester.pumpWidget(const BridgeApp());

    expect(find.text('Centro de ligação'), findsOneWidget);
    expect(find.text('Percurso dos comandos'), findsOneWidget);
    expect(find.text('iPhone'), findsOneWidget);
    expect(find.text('Computador'), findsOneWidget);
    expect(find.text('Arduino Uno'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Eventos em tempo real'), 200);
    expect(find.text('Eventos em tempo real'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('PARAGEM DE EMERGÊNCIA'), 200);
    expect(find.text('PARAGEM DE EMERGÊNCIA'), findsOneWidget);
  });

  testWidgets('shows the active bridge port after starting the server', (
    tester,
  ) async {
    await tester.pumpWidget(const BridgeApp(port: 0));

    await tester.tap(find.text('Iniciar ponte'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ponte ativa · porta '), findsOneWidget);
  });
}
