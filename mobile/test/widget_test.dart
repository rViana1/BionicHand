// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/main.dart';

void main() {
  testWidgets('asks for the local bridge address', (tester) async {
    await tester.pumpWidget(const MobileApp());

    expect(find.text('Bionic Hand Control'), findsOneWidget);
    expect(find.text('Mac address'), findsOneWidget);
    expect(find.text('Test connection'), findsOneWidget);
  });

  testWidgets('enables the test button after an address is entered', (tester) async {
    await tester.pumpWidget(const MobileApp());

    await tester.enterText(find.byType(TextField), '172.20.10.2');
    await tester.pump();

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNotNull);
  });
}
