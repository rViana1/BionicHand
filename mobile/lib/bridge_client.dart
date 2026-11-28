import 'dart:async';
import 'dart:convert';
import 'dart:io';

class BridgeClient {
  Future<bool> ping({required String host, required int port}) async {
    WebSocket? socket;
    try {
      socket = await WebSocket.connect('ws://$host:$port')
          .timeout(const Duration(seconds: 3));
      socket.add(jsonEncode({'type': 'ping'}));
      final response = await socket.first.timeout(const Duration(seconds: 3));
      return response == jsonEncode({'type': 'pong'});
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } finally {
      await socket?.close();
    }
  }
}
