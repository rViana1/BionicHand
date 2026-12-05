import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bridge/bridge_server.dart';

void main() {
  test(
    'camera positions reach the handler and invalid angles are refused',
    () async {
      final server = BridgeServer();
      final received = <List<int>>[];
      server.onPose = (values) async {
        received.add(values);
        return true;
      };
      await server.start(address: InternetAddress.loopbackIPv4, port: 0);
      final socket = await WebSocket.connect('ws://127.0.0.1:${server.port}');
      final messages = socket.asBroadcastStream();
      addTearDown(() async {
        await socket.close();
        await server.stop();
      });
      final hello = messages.first;
      socket.add(jsonEncode({'type': 'hello', 'deviceName': 'iPhone'}));
      await hello;
      final valid = messages.first;
      socket.add(
        jsonEncode({
          'type': 'pose',
          'angles': [85, 180, 90, 45, 0],
        }),
      );
      expect(jsonDecode(await valid as String)['accepted'], true);
      final invalid = messages.first;
      socket.add(
        jsonEncode({
          'type': 'pose',
          'angles': [180, 180, 90, 45, 0],
        }),
      );
      expect(jsonDecode(await invalid as String)['accepted'], false);
      expect(received, [
        [85, 180, 90, 45, 0],
      ]);
    },
  );
}
