import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:libserialport_plus/libserialport_plus.dart';

import 'servo_command.dart';

class ArduinoSerialService {
  SerialPort? _port;
  String? _portName;
  final _emgValues = StreamController<int>.broadcast();
  Timer? _reader;
  String _serialBuffer = '';
  Stream<int> get emgValues => _emgValues.stream;

  List<String> get availableArduinoPorts =>
      filterArduinoPorts(SerialPort.getAvailablePorts());

  static List<String> filterArduinoPorts(List<String> ports) => ports
      .where(
        (port) =>
            port.startsWith('/dev/cu.usbmodem') ||
            port.startsWith('/dev/cu.usbserial') ||
            port.startsWith('/dev/cu.wchusbserial') ||
            port.startsWith('/dev/cu.SLAB_USBtoUART'),
      )
      .toList();

  bool get isConnected => _port?.isOpen() ?? false;

  String? get connectedPort => isConnected ? _portName : null;

  bool refreshConnection() {
    final portName = _portName;
    if (portName != null && !availableArduinoPorts.contains(portName)) {
      disconnect();
    }
    return isConnected;
  }

  void connect(String portName) {
    disconnect();
    final port = SerialPort(portName);

    try {
      port.open();
      port.setConfig(const SerialPortConfig(baudRate: 9600));
      _port = port;
      _portName = portName;
      _reader = Timer.periodic(const Duration(milliseconds: 20), (_) {
        if (!port.isOpen()) return;
        try {
          _serialBuffer += utf8.decode(
            port.read(128, timeout: -1),
            allowMalformed: true,
          );
          final lines = _serialBuffer.split('\n');
          _serialBuffer = lines.removeLast();
          for (final line in lines) {
            if (line.startsWith('EMG:')) {
              final value = int.tryParse(line.substring(4).trim());
              if (value != null && value >= 0 && value <= 1023) {
                _emgValues.add(value);
              }
            }
          }
          if (_serialBuffer.length > 256) _serialBuffer = '';
        } catch (error) {
          _emgValues.addError(error);
          disconnect();
        }
      });
    } catch (_) {
      if (port.isOpen()) {
        port.close();
      }
      port.dispose();
      rethrow;
    }
  }

  void send(ServoCommand command) {
    final port = _port;
    if (port == null || !port.isOpen()) {
      throw StateError('Connect an Arduino port before sending commands.');
    }

    final bytes = Uint8List.fromList(utf8.encode(command.encode()));
    if (port.write(bytes, timeout: 1000) != bytes.length) {
      throw StateError('The complete servo command was not sent.');
    }
  }

  void disconnect() {
    _serialBuffer = '';
    _reader?.cancel();
    _reader = null;
    final port = _port;
    _port = null;
    _portName = null;
    if (port == null) {
      return;
    }
    if (port.isOpen()) {
      port.close();
    }
    port.dispose();
  }
}
