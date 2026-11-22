import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

enum BridgeConnectionState { disconnected, connecting, connected }

class BridgeConnection {
  BridgeConnection({
    required this.host,
    required this.port,
    Duration? heartbeatInterval,
  }) : _heartbeatInterval = heartbeatInterval ?? const Duration(seconds: 1);

  final String host;
  final int port;
  final Duration _heartbeatInterval;
  final ValueNotifier<BridgeConnectionState> state = ValueNotifier(
    BridgeConnectionState.disconnected,
  );

  WebSocket? _socket;
  StreamSubscription<dynamic>? _messages;
  Timer? _heartbeat;

  Future<void> connect() async {
    await close();
    state.value = BridgeConnectionState.connecting;
    try {
      final uri = Uri(scheme: 'ws', host: host, port: port);
      final socket = await WebSocket.connect(uri.toString());
      _socket = socket;
      _messages = socket.listen(
        _handleMessage,
        onDone: _markDisconnected,
        onError: (error, stackTrace) => _markDisconnected(),
      );
      socket.add(jsonEncode({'type': 'hello', 'deviceName': 'iPhone'}));
    } on SocketException {
      _markDisconnected();
    } on TimeoutException {
      _markDisconnected();
    }
  }

  void _handleMessage(dynamic message) {
    if (message is! String) return;
    try {
      final data = jsonDecode(message);
      if (data is Map<String, dynamic> && data['type'] == 'hello_ack') {
        state.value = BridgeConnectionState.connected;
        _heartbeat?.cancel();
        _heartbeat = Timer.periodic(_heartbeatInterval, (_) {
          _socket?.add(jsonEncode({'type': 'ping'}));
        });
      }
    } on FormatException {
      return;
    }
  }

  void _markDisconnected() {
    _heartbeat?.cancel();
    _heartbeat = null;
    _socket = null;
    state.value = BridgeConnectionState.disconnected;
  }

  Future<void> close() async {
    _heartbeat?.cancel();
    _heartbeat = null;
    await _messages?.cancel();
    _messages = null;
    final socket = _socket;
    _socket = null;
    await socket?.close();
    state.value = BridgeConnectionState.disconnected;
  }

  void dispose() {
    unawaited(close());
    state.dispose();
  }
}
