// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:bridge/main.dart';

void main() {
  testWidgets('shows the local bridge ready to start', (tester) async {
    await tester.pumpWidget(const BridgeApp());

    expect(find.text('Bionic Hand Bridge'), findsOneWidget);
    expect(find.text('Start bridge server'), findsOneWidget);
  });

  testWidgets('shows the listening port after starting the server', (tester) async {
    await tester.pumpWidget(const BridgeApp());

    await tester.tap(find.text('Start bridge server'));
    await tester.pumpAndSettle();

    expect(find.text('Listening on port 4040'), findsOneWidget);
  });
}
