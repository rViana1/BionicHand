import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'bridge_server.dart';

void main() {
  runApp(const BridgeApp());
}

class BridgeApp extends StatelessWidget {
  const BridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bionic Hand Bridge',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF08798A)),
      home: const BridgeHomePage(),
    );
  }
}

class BridgeHomePage extends StatefulWidget {
  const BridgeHomePage({super.key});

  @override
  State<BridgeHomePage> createState() => _BridgeHomePageState();
}

class _BridgeHomePageState extends State<BridgeHomePage> {
  final BridgeServer _server = BridgeServer();
  var _isStarting = false;
  var _isRunning = false;

  Future<void> _startServer() async {
    setState(() => _isStarting = true);

    await _server.start(address: InternetAddress.anyIPv4, port: 4040);

    if (!mounted) {
      return;
    }
    setState(() {
      _isStarting = false;
      _isRunning = true;
    });
  }

  @override
  void dispose() {
    unawaited(_server.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bionic Hand Bridge')),
      body: Center(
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
                  Text('Wired connection proof', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 12),
                  Text('This Mac will receive a connection test from the iPhone before hardware control is enabled.'),
                  SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isRunning || _isStarting ? null : _startServer,
                    child: Text(_isStarting ? 'Starting server' : 'Start bridge server'),
                  ),
                  if (_isRunning) ...[
                    SizedBox(height: 12),
                    Text('Listening on port ${_server.port}'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
