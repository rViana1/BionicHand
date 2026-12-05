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
    Duration? acknowledgementTimeout,
  }) : _heartbeatInterval = heartbeatInterval ?? const Duration(seconds: 1),
       _acknowledgementTimeout =
           acknowledgementTimeout ?? const Duration(seconds: 3);

  final String host;
  final int port;
  final Duration _heartbeatInterval;
  final Duration _acknowledgementTimeout;
  final ValueNotifier<BridgeConnectionState> state = ValueNotifier(
    BridgeConnectionState.disconnected,
  );

  WebSocket? _socket;
  StreamSubscription<dynamic>? _messages;
  Timer? _heartbeat;
  Timer? _acknowledgementTimer;
  var _isDisposed = false;
  final emg = ValueNotifier<int?>(null);
  final emgSample = ValueNotifier<int>(0);
  Timer? _emgTimeout;
  final Map<String, Completer<bool>> _demoResponses = {};
  Completer<bool>? _poseResponse;

  Future<bool> sendPose(List<int> angles) async {
    if (state.value != BridgeConnectionState.connected ||
        _poseResponse != null) {
      return false;
    }
    final response = Completer<bool>();
    _poseResponse = response;
    _socket?.add(jsonEncode({'type': 'pose', 'angles': angles}));
    try {
      return await response.future.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      return false;
    } finally {
      _poseResponse = null;
    }
  }

  Future<void> connect() async {
    await close();
    _setState(BridgeConnectionState.connecting);
    try {
      final uri = Uri(scheme: 'ws', host: host, port: port);
      final socket = await WebSocket.connect(uri.toString())
          .timeout(_acknowledgementTimeout);
      _socket = socket;
      _messages = socket.listen(
        _handleMessage,
        onDone: _markDisconnected,
        onError: (error, stackTrace) => _markDisconnected(),
      );
      socket.add(jsonEncode({'type': 'hello', 'deviceName': 'iPhone'}));
      _acknowledgementTimer = Timer(_acknowledgementTimeout, _markDisconnected);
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
      if (data is Map<String, dynamic> && data['type'] == 'pose_ack') {
        if (_poseResponse?.isCompleted == false) {
          _poseResponse!.complete(data['accepted'] == true);
        }
      }
      if (data is Map<String, dynamic> && data['type'] == 'emg') {
        final value = data['value'];
        if (value is int && value >= 0 && value <= 1023) {
          emg.value = value;
          emgSample.value++;
          _emgTimeout?.cancel();
          _emgTimeout = Timer(const Duration(seconds: 2), () {
            if (!_isDisposed) {
              emg.value = null;
              emgSample.value++;
            }
          });
        }
      }
      if (data is Map<String, dynamic> && data['type'] == 'hello_ack') {
        _acknowledgementTimer?.cancel();
        _acknowledgementTimer = null;
        _setState(BridgeConnectionState.connected);
        _heartbeat?.cancel();
        _heartbeat = Timer.periodic(_heartbeatInterval, (_) {
          _socket?.add(jsonEncode({'type': 'ping'}));
        });
      }
      if (data is Map<String, dynamic> && data['type'] == 'demo_ack') {
        final action = data['action'] as String?;
        final accepted = data['accepted'] == true;
        _demoResponses.remove(action)?.complete(accepted);
      }
    } on FormatException {
      return;
    }
  }

  Future<bool> sendDemo(String action) async {
    if (state.value != BridgeConnectionState.connected ||
        (action != 'open' && action != 'close')) {
      return false;
    }
    if (_demoResponses.isNotEmpty) return false;
    final response = Completer<bool>();
    _demoResponses[action] = response;
    _socket?.add(jsonEncode({'type': 'demo', 'action': action}));
    try {
      return await response.future.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      _demoResponses.remove(action);
      return false;
    }
  }

  void _markDisconnected() {
    _emgTimeout?.cancel();
    emg.value = null;
    _heartbeat?.cancel();
    _heartbeat = null;
    _acknowledgementTimer?.cancel();
    _acknowledgementTimer = null;
    final socket = _socket;
    _socket = null;
    for (final response in _demoResponses.values) {
      response.complete(false);
    }
    _demoResponses.clear();
    if (socket != null) unawaited(socket.close());
    _setState(BridgeConnectionState.disconnected);
  }

  void _setState(BridgeConnectionState nextState) {
    if (!_isDisposed) state.value = nextState;
  }

  Future<void> close() async {
    if (_isDisposed) return;
    _heartbeat?.cancel();
    _heartbeat = null;
    _acknowledgementTimer?.cancel();
    _acknowledgementTimer = null;
    await _messages?.cancel();
    _messages = null;
    final socket = _socket;
    _socket = null;
    await socket?.close();
    _setState(BridgeConnectionState.disconnected);
  }

  void dispose() {
    _isDisposed = true;
    _heartbeat?.cancel();
    _acknowledgementTimer?.cancel();
    final messages = _messages;
    final socket = _socket;
    _messages = null;
    _socket = null;
    if (messages != null) unawaited(messages.cancel());
    if (socket != null) unawaited(socket.close());
    state.dispose();
    emg.dispose();
    _emgTimeout?.cancel();
    emgSample.dispose();
  }
}
