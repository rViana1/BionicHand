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

  test('acknowledges an identified iPhone client', () async {
    final server = BridgeServer();
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    addTearDown(server.stop);

    final socket = await WebSocket.connect('ws://127.0.0.1:${server.port}');
    addTearDown(socket.close);

    socket.add(jsonEncode({'type': 'hello', 'deviceName': 'iPhone'}));

    expect(
      await socket.first.timeout(const Duration(milliseconds: 250)),
      jsonEncode({'type': 'hello_ack', 'transport': 'network'}),
    );
  });

  test(
    'publishes the identified iPhone connection and disconnection',
    () async {
      final server = BridgeServer();
      await server.start(address: InternetAddress.loopbackIPv4, port: 0);
      addTearDown(server.stop);

      final connected = server.clientStatuses.firstWhere(
        (status) => status.isConnected,
      );
      final socket = await WebSocket.connect('ws://127.0.0.1:${server.port}');
      socket.add(jsonEncode({'type': 'hello', 'deviceName': 'iPhone'}));
      await socket.first;

      final connectedStatus = await connected;
      expect(connectedStatus.deviceName, 'iPhone');
      expect(connectedStatus.address, '127.0.0.1');

      final disconnected = server.clientStatuses.firstWhere(
        (status) => !status.isConnected,
      );
      await socket.close();

      expect((await disconnected).isConnected, isFalse);
    },
  );

  test('marks an inactive iPhone disconnected after the timeout', () async {
    final server = BridgeServer(
      inactivityTimeout: const Duration(milliseconds: 40),
    );
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    addTearDown(server.stop);

    final socket = await WebSocket.connect('ws://127.0.0.1:${server.port}');
    addTearDown(socket.close);
    final disconnected = server.clientStatuses.firstWhere(
      (status) => !status.isConnected,
    );

    socket.add(jsonEncode({'type': 'hello', 'deviceName': 'iPhone'}));
    await socket.first;

    expect(
      (await disconnected.timeout(const Duration(milliseconds: 250)))
          .isConnected,
      isFalse,
    );
  });
}
