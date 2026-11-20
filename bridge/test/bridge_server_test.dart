import 'dart:convert';
import 'dart:io';

import 'package:bridge/bridge_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('replies pong to a websocket ping', () async {
    final server = BridgeServer();
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    addTearDown(server.stop);

    final socket = await WebSocket.connect('ws://127.0.0.1:${server.port}');
    addTearDown(socket.close);

    socket.add(jsonEncode({'type': 'ping'}));

    expect(await socket.first, jsonEncode({'type': 'pong'}));
  });
}
