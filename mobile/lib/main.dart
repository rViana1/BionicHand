import 'package:flutter/material.dart';

import 'bridge_connection.dart';
import 'emg_panel.dart';
import 'camera_page.dart';
import 'screen_layouts.dart';

void main() {
  runApp(const MobileApp());
}

class MobileApp extends StatelessWidget {
  const MobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF087F8C);
    return MaterialApp(
      title: 'Bionic Hand Control',
      themeMode: ThemeMode.system,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF4F7F7),
        useMaterial3: true,
        navigationBarTheme: const NavigationBarThemeData(
          height: 64,
          iconTheme: WidgetStatePropertyAll(IconThemeData(size: 24)),
          labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12)),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        navigationBarTheme: const NavigationBarThemeData(
          height: 64,
          iconTheme: WidgetStatePropertyAll(IconThemeData(size: 24)),
          labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12)),
        ),
      ),
      home: const HandControlShell(),
    );
  }
}

class HandControlShell extends StatefulWidget {
  const HandControlShell({super.key});

  @override
  State<HandControlShell> createState() => _HandControlShellState();
}

class _HandControlShellState extends State<HandControlShell> {
  var _currentIndex = 0;
  final _addressController = TextEditingController();
  BridgeConnection? _connection;
  var _connectionState = BridgeConnectionState.disconnected;

  void _connectBridge() {
    final host = _addressController.text.trim();
    if (host.isEmpty) return;
    _connection?.dispose();
    final connection = BridgeConnection(host: host, port: 4040);
    connection.emgSample.addListener(() {
      if (mounted) setState(() {});
    });
    connection.state.addListener(() {
      if (mounted) setState(() => _connectionState = connection.state.value);
    });
    setState(() {
      _connection = connection;
      _connectionState = BridgeConnectionState.connecting;
    });
    connection.connect();
  }

  Future<bool> _sendDemo(String action) async {
    final connection = _connection;
    if (connection == null) return false;
    return connection.sendDemo(action);
  }

  Widget _settings() => _ConnectionSettingsPage(
    controller: _addressController,
    state: _connectionState,
    onConnect: _connectBridge,
    onDemo: _sendDemo,
    tools: [
      const ScreenHeading('Mais', 'Ferramentas da sessão e preferências.'),
      SurfacePanel(
        children: [
          ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Diagnóstico'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openLayout(
              'Diagnóstico',
              DiagnosticsLayout(
                bridgeConnected:
                    _connectionState == BridgeConnectionState.connected,
                emg: _connection?.emg.value,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.school_outlined),
            title: const Text('Demonstração'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openLayout(
              'Demonstração',
              DemonstrationLayout(
                enabled: _connectionState == BridgeConnectionState.connected,
                onDemo: _sendDemo,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Perfis e acessibilidade'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openLayout('Perfis', const ProfilesLayout()),
          ),
        ],
      ),
    ],
  );

  void _openLayout(String title, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _connection?.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomePage(
        connectionState: _connectionState,
        openControl: () => setState(() => _currentIndex = 1),
        configureConnection: () => setState(() => _currentIndex = 3),
      ),
      _DemoControlPage(
        connected: _connectionState == BridgeConnectionState.connected,
        onDemo: _sendDemo,
      ),
      ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const ScreenHeading(
            'Monitorização',
            'Sinal muscular, calibração e controlo por câmara.',
          ),
          EmgPanel(value: _connection?.emg.value, onCommand: _sendDemo),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CameraPage(
                  onPose: (angles) async =>
                      await _connection?.sendPose(angles) ?? false,
                ),
              ),
            ),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Abrir câmara'),
          ),
        ],
      ),
      _settings(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Controlo',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart),
            label: 'Monitor',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Mais',
          ),
        ],
      ),
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage({
    required this.connectionState,
    required this.openControl,
    required this.configureConnection,
  });

  final BridgeConnectionState connectionState;
  final VoidCallback openControl;
  final VoidCallback configureConnection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final connected = connectionState == BridgeConnectionState.connected;
    final connecting = connectionState == BridgeConnectionState.connecting;
    final title = connected
        ? 'Ligação confirmada'
        : connecting
        ? 'A ligar à ponte'
        : 'Sem ligação';
    final description = connected
        ? 'Sessão pronta para controlo e demonstração.'
        : connecting
        ? 'A aguardar confirmação do Mac.'
        : 'Configure o endereço da ponte no Mac para começar.';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text(
          'BIONIC / HAND CONTROL',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: colors.primary, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(description, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        _StatusBadge(
          label: connected
              ? 'Ligação confirmada · Rede local'
              : connecting
              ? 'A ligar à ponte'
              : 'Sem ligação à ponte',
          icon: connected ? Icons.check_circle_rounded : Icons.info_outline,
        ),
        const SizedBox(height: 16),
        if (!connected) ...[
          const _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vamos ligar a mão',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  '1. Abra a bridge no Mac.\n2. Ligue o Arduino por USB.\n3. Ligue o iPhone à rede local do Mac.',
                ),
                SizedBox(height: 12),
                DetailRow('Controlo físico', 'A aguardar ligação'),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _SectionCard(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Representação ilustrativa',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.back_hand_outlined, size: 104, color: colors.primary),
              Text(
                'Mão aberta',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Cinco dedos · sem retorno físico de posição',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Bridge desktop',
                value: connected ? 'Ligado' : 'Desligado',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Arduino Uno · USB',
                value: connected ? 'A verificar' : 'A aguardar',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: connected ? openControl : configureConnection,
          icon: Icon(connected ? Icons.tune_rounded : Icons.settings_ethernet),
          label: Text(
            connected ? 'Abrir controlo em direto' : 'Configurar ligação',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Confirme que a zona de movimento está livre antes de enviar comandos.',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ConnectionSettingsPage extends StatelessWidget {
  const _ConnectionSettingsPage({
    required this.controller,
    required this.state,
    required this.onConnect,
    required this.onDemo,
    this.tools = const [],
  });

  final TextEditingController controller;
  final BridgeConnectionState state;
  final VoidCallback onConnect;
  final Future<bool> Function(String action) onDemo;
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) {
    final connecting = state == BridgeConnectionState.connecting;
    final connected = state == BridgeConnectionState.connected;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ...tools,
        Icon(
          Icons.settings_ethernet_rounded,
          size: 52,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Ligação à ponte',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Introduza o endereço IP mostrado pelo Mac. Funciona por Wi-Fi ou USB tethering.',
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Endereço do Mac',
                  hintText: 'Exemplo: 192.168.1.20',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: connecting ? null : onConnect,
                icon: Icon(
                  connected ? Icons.check_circle_rounded : Icons.link_rounded,
                ),
                label: Text(
                  connecting
                      ? 'A ligar…'
                      : connected
                      ? 'Ligação ativa'
                      : 'Ligar à ponte',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Demonstração',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Use estes controlos apenas com a zona de movimento livre.',
              ),
              const SizedBox(height: 16),
              _DemoHoldButton(
                label: 'Abrir mão',
                icon: Icons.pan_tool_alt_outlined,
                enabled: connected,
                onCommand: () => onDemo('open'),
              ),
              const SizedBox(height: 12),
              _DemoHoldButton(
                label: 'Fechar mão',
                icon: Icons.back_hand_outlined,
                enabled: connected,
                onCommand: () => onDemo('close'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DemoHoldButton extends StatelessWidget {
  const _DemoHoldButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onCommand,
  });
  final String label;
  final IconData icon;
  final bool enabled;
  final Future<bool> Function() onCommand;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: enabled
        ? () {
            onCommand();
          }
        : null,
    child: Opacity(
      opacity: enabled ? 1 : .45,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Icon(icon), const SizedBox(width: 10), Text(label)],
        ),
      ),
    ),
  );
}

class _DemoControlPage extends StatelessWidget {
  const _DemoControlPage({required this.connected, required this.onDemo});
  final bool connected;
  final Future<bool> Function(String) onDemo;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Controlo em direto',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      const ManualLayout(),
      const SizedBox(height: 24),
      _SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Demonstração', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Confirme que a zona de movimento está livre.'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: connected ? () => onDemo('open') : null,
              icon: const Icon(Icons.pan_tool_alt_outlined),
              label: const Text('Abrir mão'),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: connected ? () => onDemo('close') : null,
              icon: const Icon(Icons.back_hand_outlined),
              label: const Text('Fechar mão'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ],
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1B3038)
          : Colors.white,
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: colors.primary, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
