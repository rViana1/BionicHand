import 'package:flutter/material.dart';

import 'bridge_client.dart';

void main() {
  runApp(const MobileApp());
}

class MobileApp extends StatelessWidget {
  const MobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bionic Hand Control',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF08798A)),
      home: const ConnectionPage(),
    );
  }
}

class ConnectionPage extends StatefulWidget {
  const ConnectionPage({super.key});

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<ConnectionPage> {
  final TextEditingController _addressController = TextEditingController();
  var _isTesting = false;
  bool? _connected;

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _connected = null;
    });

    final connected = await BridgeClient().ping(
      host: _addressController.text.trim(),
      port: 4040,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _isTesting = false;
      _connected = connected;
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bionic Hand Control')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Wired connection proof', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text('Enter the local address shown by the Mac bridge.'),
            const SizedBox(height: 24),
            TextField(
              controller: _addressController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Mac address',
                hintText: 'Example: 172.20.10.2',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _addressController.text.trim().isEmpty || _isTesting ? null : _testConnection,
              child: Text(_isTesting ? 'Testing connection' : 'Test connection'),
            ),
            if (_connected != null) ...[
              const SizedBox(height: 12),
              Text(_connected! ? 'Connection confirmed' : 'Connection failed'),
            ],
          ],
        ),
      ),
    );
  }
}
