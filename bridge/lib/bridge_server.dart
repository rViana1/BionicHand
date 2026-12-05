import 'dart:async';
import 'dart:convert';
import 'dart:io';

class BridgeClientStatus {
  const BridgeClientStatus({
    required this.isConnected,
    this.deviceName,
    this.address,
    this.lastActivity,
  });

  final bool isConnected;
  final String? deviceName;
  final String? address;
  final DateTime? lastActivity;
}

typedef DemoCommandHandler = Future<bool> Function(String action);

class BridgeServer {
  Future<bool> Function(List<int>)? onPose;
  BridgeServer({Duration? inactivityTimeout, DemoCommandHandler? onDemoCommand})
    : _inactivityTimeout = inactivityTimeout ?? const Duration(seconds: 3),
      _onDemoCommand = onDemoCommand; // ignore: prefer_initializing_formals

  HttpServer? _server;
  final Duration _inactivityTimeout;
  final StreamController<BridgeClientStatus> _clientStatuses =
      StreamController.broadcast();
  final StreamController<int> _emgValues = StreamController.broadcast();
  Timer? _inactivityTimer;
  WebSocket? _identifiedSocket;
  BridgeClientStatus? _currentClient;
  final DemoCommandHandler? _onDemoCommand;

  int get port => _server!.port;
  Stream<BridgeClientStatus> get clientStatuses => _clientStatuses.stream;
  Stream<int> get emgValues => _emgValues.stream;

  void publishEmg(int value) {
    _emgValues.add(value);
    final socket = _identifiedSocket;
    if (socket?.readyState == WebSocket.open) {
      socket!.add(jsonEncode({'type': 'emg', 'value': value}));
    }
  }

  Future<void> start({
    required InternetAddress address,
    required int port,
  }) async {
    _server = await HttpServer.bind(address, port);
    _server!.listen((request) async {
      if (!WebSocketTransformer.isUpgradeRequest(request)) {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
        return;
      }
      final remoteAddress = request.connectionInfo?.remoteAddress.address;
      final socket = await WebSocketTransformer.upgrade(request);
      _handleSocket(socket, remoteAddress: remoteAddress);
    });
  }

  void _handleSocket(WebSocket socket, {required String? remoteAddress}) {
    String? deviceName;
    socket.listen((message) {
      final identifiedName = message is String
          ? _helloDeviceName(message)
          : null;
      if (identifiedName != null) {
        deviceName = identifiedName;
        _markActive(socket, identifiedName, remoteAddress);
        socket.add(jsonEncode({'type': 'hello_ack', 'transport': 'network'}));
        return;
      }
      if (message is String && _isPing(message)) {
        socket.add(jsonEncode({'type': 'pong'}));
        if (deviceName != null) {
          _markActive(socket, deviceName!, remoteAddress);
        }
      }
      if (message is String && deviceName != null) {
        unawaited(_handleDemoCommand(socket, message));
      }
    }, onDone: () => _markDisconnected(socket));
  }

  Future<void> _handleDemoCommand(WebSocket socket, String message) async {
    try {
      final data = jsonDecode(message);
      if (data is Map<String, dynamic> && data['type'] == 'pose') {
        final values = data['angles'];
        var accepted = false;
        if (values is List &&
            values.length == 5 &&
            values.every((v) => v is int && v >= 0 && v <= 180) &&
            values.first <= 85) {
          accepted = await onPose?.call(values.cast<int>()) ?? false;
        }
        if (socket.readyState == WebSocket.open) {
          socket.add(jsonEncode({'type': 'pose_ack', 'accepted': accepted}));
        }
        return;
      }
      final action = data is Map<String, dynamic> && data['type'] == 'demo'
          ? data['action'] as String?
          : null;
      if (action != 'open' && action != 'close') return;
      final accepted = await _onDemoCommand?.call(action!) ?? false;
      socket.add(
        jsonEncode({
          'type': 'demo_ack',
          'action': action,
          'accepted': accepted,
        }),
      );
    } on FormatException {
      return;
    }
  }

  String? _helloDeviceName(String message) {
    try {
      final data = jsonDecode(message);
      final isValidHello =
          data is Map<String, dynamic> &&
          data['type'] == 'hello' &&
          data['deviceName'] == 'iPhone';
      return isValidHello ? data['deviceName'] as String : null;
    } on FormatException {
      return null;
    }
  }

  void _markActive(WebSocket socket, String deviceName, String? remoteAddress) {
    _identifiedSocket = socket;
    _inactivityTimer?.cancel();
    final status = BridgeClientStatus(
      isConnected: true,
      deviceName: deviceName,
      address: remoteAddress ?? 'Endereço indisponível',
      lastActivity: DateTime.now(),
    );
    _currentClient = status;
    _clientStatuses.add(status);
    _inactivityTimer = Timer(
      _inactivityTimeout,
      () => _markDisconnected(socket),
    );
  }

  void _markDisconnected(WebSocket socket) {
    if (!identical(_identifiedSocket, socket)) return;
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
    _identifiedSocket = null;
    if (_currentClient != null) {
      _currentClient = null;
      _clientStatuses.add(const BridgeClientStatus(isConnected: false));
    }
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
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
    _identifiedSocket = null;
    _currentClient = null;
    await _server?.close(force: true);
    _server = null;
    await _emgValues.close();
  }
}
