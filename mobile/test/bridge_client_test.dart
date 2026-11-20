import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/bridge_client.dart';

void main() {
  test('reports success when the bridge returns pong', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.transform(WebSocketTransformer()).listen((socket) {
      socket.listen((message) {
        if (message == jsonEncode({'type': 'ping'})) {
          socket.add(jsonEncode({'type': 'pong'}));
        }
      });
    });

    final connected = await BridgeClient().ping(
      host: '127.0.0.1',
      port: server.port,
    );

    expect(connected, isTrue);
  });
}
