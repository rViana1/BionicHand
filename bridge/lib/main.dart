import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'arduino_serial_service.dart';
import 'bridge_server.dart';

void main() {
  runApp(const BridgeApp());
}

class BridgeApp extends StatelessWidget {
  const BridgeApp({super.key, this.port = 4040});

  final int port;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bionic Hand Bridge',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF08798A)),
      home: BridgeHomePage(port: port),
    );
  }
}

class BridgeHomePage extends StatefulWidget {
  const BridgeHomePage({super.key, required this.port});

  final int port;

  @override
  State<BridgeHomePage> createState() => _BridgeHomePageState();
}

class _BridgeHomePageState extends State<BridgeHomePage> {
  final BridgeServer _server = BridgeServer();
  final ArduinoSerialService _arduino = ArduinoSerialService();
  var _isStarting = false;
  var _isRunning = false;
  List<String> _ports = const [];
  String? _selectedPort;
  String? _arduinoError;

  Future<void> _startServer() async {
    setState(() => _isStarting = true);

    await _server.start(address: InternetAddress.anyIPv4, port: widget.port);

    if (!mounted) {
      return;
    }
    setState(() {
      _isStarting = false;
      _isRunning = true;
    });
  }

  void _findArduinoPort() {
    try {
      final ports = _arduino.availableArduinoPorts;
      setState(() {
        _ports = ports;
        _selectedPort = ports.isEmpty ? null : ports.first;
        _arduinoError = ports.isEmpty
            ? 'No Arduino USB port found. Check the cable and power.'
            : null;
      });
    } catch (error) {
      setState(() => _arduinoError = 'Could not list serial ports: $error');
    }
  }

  void _connectArduino() {
    final port = _selectedPort;
    if (port == null) {
      return;
    }
    try {
      _arduino.connect(port);
      setState(() => _arduinoError = null);
    } catch (error) {
      setState(() => _arduinoError = 'Could not connect to Arduino: $error');
    }
  }

  @override
  void dispose() {
    unawaited(_server.stop());
    _arduino.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bionic Hand Bridge')),
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              margin: EdgeInsets.all(24),
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Local connection proof',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'This Mac will receive a connection test from the iPhone before hardware control is enabled.',
                    ),
                    SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isRunning || _isStarting
                          ? null
                          : _startServer,
                      child: Text(
                        _isStarting ? 'Starting server' : 'Start bridge server',
                      ),
                    ),
                    if (_isRunning) ...[
                      SizedBox(height: 12),
                      Text('Listening on port ${_server.port}'),
                    ],
                    SizedBox(height: 32),
                    Text(
                      'Arduino USB',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Select the Arduino Uno serial port. It will use 9600 baud.',
                    ),
                    SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _findArduinoPort,
                      child: Text('Find Arduino port'),
                    ),
                    if (_ports.isNotEmpty) ...[
                      SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedPort,
                        decoration: InputDecoration(labelText: 'Serial port'),
                        items: _ports
                            .map(
                              (port) => DropdownMenuItem(
                                value: port,
                                child: Text(port),
                              ),
                            )
                            .toList(),
                        onChanged: (port) =>
                            setState(() => _selectedPort = port),
                      ),
                      SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _arduino.isConnected
                            ? null
                            : _connectArduino,
                        child: Text(
                          _arduino.isConnected
                              ? 'Arduino connected'
                              : 'Connect Arduino',
                        ),
                      ),
                    ],
                    if (_arduino.isConnected) ...[
                      SizedBox(height: 12),
                      Text(
                        'Connected to ${_arduino.connectedPort} at 9600 baud',
                      ),
                    ],
                    if (_arduinoError != null) ...[
                      SizedBox(height: 12),
                      Text(_arduinoError!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
