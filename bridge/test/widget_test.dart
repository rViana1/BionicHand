import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bridge/bridge_server.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bridge/main.dart';

void main() {
  testWidgets('opens diagnostics and manual layout from the sidebar', (
    tester,
  ) async {
    await tester.pumpWidget(const BridgeApp());
    await tester.tap(find.text('Controlo'));
    await tester.pumpAndSettle();
    expect(find.text('Preparar e enviar'), findsOneWidget);
    await tester.tap(find.text('Diagnóstico'));
    await tester.pumpAndSettle();
    expect(find.text('Servomotores'), findsOneWidget);
  });
  testWidgets('shows the connection centre dashboard', (tester) async {
    await tester.pumpWidget(const BridgeApp());

    expect(find.text('Centro de ligação'), findsOneWidget);
    expect(find.text('Percurso dos comandos'), findsOneWidget);
    expect(find.text('iPhone'), findsOneWidget);
    expect(find.text('Computador'), findsOneWidget);
    expect(find.text('Arduino Uno'), findsOneWidget);
    expect(find.text('Rede local'), findsOneWidget);
    expect(find.text('USB · 9600 baud'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Eventos em tempo real'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Eventos em tempo real'), findsOneWidget);
    expect(find.text('HORA'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('PARAGEM DE EMERGÊNCIA'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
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

  testWidgets('shows an identified iPhone in the connection route', (
    tester,
  ) async {
    final statuses = StreamController<BridgeClientStatus>();
    addTearDown(statuses.close);
    await tester.pumpWidget(BridgeApp(clientStatuses: statuses.stream));

    statuses.add(
      BridgeClientStatus(
        isConnected: true,
        deviceName: 'iPhone',
        address: '127.0.0.1',
        lastActivity: DateTime.now(),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Ligado · 127.0.0.1'), findsOneWidget);
  });

  testWidgets('shows the Mac network address after the bridge starts', (
    tester,
  ) async {
    await tester.pumpWidget(
      BridgeApp(port: 0, networkAddresses: const ['192.168.1.20']),
    );

    await tester.tap(find.text('Iniciar ponte'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Endereço do Mac'),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Endereço do Mac'), findsOneWidget);
    expect(find.text('192.168.1.20'), findsOneWidget);
  });
}
