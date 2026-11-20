import 'dart:convert';
import 'dart:io';

class BridgeServer {
  HttpServer? _server;

  int get port => _server!.port;

  Future<void> start({
    required InternetAddress address,
    required int port,
  }) async {
    _server = await HttpServer.bind(address, port);
    _server!.transform(WebSocketTransformer()).listen(_handleSocket);
  }

  void _handleSocket(WebSocket socket) {
    socket.listen((message) {
      if (message is String && _isPing(message)) {
        socket.add(jsonEncode({'type': 'pong'}));
      }
    });
  }

  bool _isPing(String message) {
    try {
      final data = jsonDecode(message);
      return data is Map<String, dynamic> && data['type'] == 'ping';
    } on FormatException {
      return false;
    }
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }
}
