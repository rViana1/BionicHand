import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/bridge_connection.dart';

void main() {
  test(
    'receives repeated EMG samples and rejects invalid ADC values',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.transform(WebSocketTransformer()).listen((socket) {
        socket.listen((message) {
          if ((jsonDecode(message as String) as Map)['type'] == 'hello') {
            socket.add(jsonEncode({'type': 'hello_ack'}));
            for (final value in [150, 150, 2048]) {
              socket.add(jsonEncode({'type': 'emg', 'value': value}));
            }
          }
        });
      });
      final connection = BridgeConnection(host: '127.0.0.1', port: server.port);
      addTearDown(() async {
        connection.dispose();
        await server.close(force: true);
      });
      await connection.connect();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(connection.emg.value, 150);
      expect(connection.emgSample.value, 2);
    },
  );
  test('identifies the iPhone before sending periodic heartbeats', () async {
    final received = <Map<String, dynamic>>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.transform(WebSocketTransformer()).listen((socket) {
      socket.listen((message) {
        final decoded = jsonDecode(message as String) as Map<String, dynamic>;
        received.add(decoded);
        if (decoded['type'] == 'hello') {
          socket.add(jsonEncode({'type': 'hello_ack', 'transport': 'network'}));
        }
      });
    });

    final connection = BridgeConnection(
      host: '127.0.0.1',
      port: server.port,
      heartbeatInterval: const Duration(milliseconds: 20),
    );
    addTearDown(() async {
      await connection.close();
      await server.close(force: true);
    });

    await connection.connect();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(connection.state.value, BridgeConnectionState.connected);
    expect(received.first, {'type': 'hello', 'deviceName': 'iPhone'});
    expect(received.any((message) => message['type'] == 'ping'), isTrue);
  });

  test(
    'returns to disconnected when the bridge does not acknowledge hello',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.transform(WebSocketTransformer()).listen((socket) {
        socket.listen((_) {});
      });

      final connection = BridgeConnection(
        host: '127.0.0.1',
        port: server.port,
        acknowledgementTimeout: const Duration(milliseconds: 40),
      );
      addTearDown(() async {
        await connection.close();
        await server.close(force: true);
      });

      await connection.connect();
      await Future<void>.delayed(const Duration(milliseconds: 70));

      expect(connection.state.value, BridgeConnectionState.disconnected);
    },
  );
}
