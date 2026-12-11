import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'arduino_serial_service.dart';
import 'bridge_server.dart';
import 'servo_command.dart';
import 'emg_panel.dart';
import 'camera_page.dart';
import 'screen_layouts.dart';

typedef NetworkAddressLoader = Future<List<String>> Function();

void main() {
  runApp(const BridgeApp());
}

Future<List<String>> _loadNetworkAddresses() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLoopback: false,
    includeLinkLocal: false,
  );
  final addresses = <String>{
    for (final interface in interfaces)
      for (final address in interface.addresses) address.address,
  };
  return addresses.toList()..sort();
}

class BridgeApp extends StatelessWidget {
  const BridgeApp({
    super.key,
    this.port = 4040,
    this.server,
    this.clientStatuses,
    this.networkAddressLoader,
    this.networkAddresses,
  });

  final int port;
  final BridgeServer? server;
  final Stream<BridgeClientStatus>? clientStatuses;
  final NetworkAddressLoader? networkAddressLoader;
  final List<String>? networkAddresses;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF087F8C);
    return MaterialApp(
      title: 'Bionic Hand Bridge',
      themeMode: ThemeMode.system,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF4F7F7),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: BridgeHomePage(
        port: port,
        server: server,
        clientStatuses: clientStatuses,
        networkAddressLoader: networkAddressLoader,
        networkAddresses: networkAddresses,
      ),
    );
  }
}

class BridgeHomePage extends StatefulWidget {
  const BridgeHomePage({
    super.key,
    required this.port,
    this.server,
    this.clientStatuses,
    this.networkAddressLoader,
    this.networkAddresses,
  });

  final int port;
  final BridgeServer? server;
  final Stream<BridgeClientStatus>? clientStatuses;
  final NetworkAddressLoader? networkAddressLoader;
  final List<String>? networkAddresses;

  @override
  State<BridgeHomePage> createState() => _BridgeHomePageState();
}

class _BridgeHomePageState extends State<BridgeHomePage> {
  late final BridgeServer _server;
  final ArduinoSerialService _arduino = ArduinoSerialService();
  final List<_BridgeEvent> _events = [
    const _BridgeEvent('—', 'Ponte preparada para iniciar', 'A aguardar'),
    const _BridgeEvent('—', 'Arduino não ligado', 'A aguardar'),
  ];
  var _isStarting = false;
  var _isRunning = false;
  List<String> _ports = const [];
  String? _selectedPort;
  String? _arduinoError;
  BridgeClientStatus? _iPhoneStatus;
  StreamSubscription<BridgeClientStatus>? _clientStatusSubscription;
  List<String> _networkAddresses = const [];
  var _showDevices = false;
  var _section = 'Visão geral';
  int? _emgValue;
  StreamSubscription<int>? _emgSubscription;

  @override
  void initState() {
    super.initState();
    _server = widget.server ?? BridgeServer(onDemoCommand: _sendDemoCommand);
    _server.onPose = _sendPose;
    _networkAddresses = widget.networkAddresses ?? const [];
    _clientStatusSubscription =
        (widget.clientStatuses ?? _server.clientStatuses).listen(
          _onClientStatus,
        );
    _emgSubscription = _arduino.emgValues.listen(
      _onEmgValue,
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _emgValue = null;
            _arduinoError = 'Ligação série interrompida: $error';
          });
        }
      },
    );
  }

  void _onEmgValue(int value) {
    _server.publishEmg(value);
    if (mounted) setState(() => _emgValue = value);
  }

  Future<bool> _sendPose(List<int> values) async {
    if (!_arduino.refreshConnection()) return false;
    try {
      _arduino.send(
        ServoCommand(
          thumb: values[0],
          index: values[1],
          middle: values[2],
          ring: values[3],
          little: values[4],
        ),
      );
      return true;
    } catch (error) {
      if (mounted) {
        setState(() => _arduinoError = 'Falha ao enviar posição: $error');
      }
      return false;
    }
  }

  void _onClientStatus(BridgeClientStatus status) {
    if (!mounted) return;
    final wasConnected = _iPhoneStatus?.isConnected ?? false;
    setState(() {
      _iPhoneStatus = status;
      if (wasConnected != status.isConnected) {
        _events.insert(
          0,
          _BridgeEvent(
            'agora',
            status.isConnected
                ? '${status.deviceName} ligado (${status.address})'
                : 'iPhone desligado',
            status.isConnected ? 'OK' : 'Atenção',
          ),
        );
      }
    });
  }

  Future<bool> _sendDemoCommand(String action) async {
    if (!_arduino.isConnected) {
      if (mounted) {
        setState(
          () => _events.insert(
            0,
            _BridgeEvent(
              _timeNow(),
              'Demo $action recusada: Arduino desligado',
              'Erro',
            ),
          ),
        );
      }
      return false;
    }
    try {
      if (action == 'open') {
        _arduino.send(
          ServoCommand(thumb: 0, index: 0, middle: 0, ring: 0, little: 0),
        );
      } else {
        final closeSequence = ServoCommand.demonstrationCloseSequence();
        _arduino.send(closeSequence.first);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        _arduino.send(closeSequence.last);
      }
      if (mounted) {
        setState(
          () => _events.insert(
            0,
            _BridgeEvent(
              _timeNow(),
              action == 'open' ? 'Demo: abrir mão' : 'Demo: fechar mão',
              'OK',
            ),
          ),
        );
      }
      return true;
    } catch (_) {
      if (mounted) {
        setState(
          () => _events.insert(
            0,
            _BridgeEvent(_timeNow(), 'Falha ao enviar demo', 'Erro'),
          ),
        );
      }
      return false;
    }
  }

  String _timeNow() {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
  }

  Future<void> _startServer() async {
    setState(() => _isStarting = true);
    try {
      await _server.start(address: InternetAddress.anyIPv4, port: widget.port);
      if (!mounted) return;
      setState(() {
        _isStarting = false;
        _isRunning = true;
        _events.insert(
          0,
          _BridgeEvent(_timeNow(), 'Ponte local iniciada', 'OK'),
        );
      });
      unawaited(_refreshNetworkAddresses());
    } on SocketException catch (error) {
      if (!mounted) return;
      setState(() {
        _isStarting = false;
        _events.insert(
          0,
          _BridgeEvent(_timeNow(), 'Não foi possível iniciar a ponte', 'Erro'),
        );
        _arduinoError = error.message;
      });
    }
  }

  Future<void> _refreshNetworkAddresses() async {
    if (widget.networkAddresses != null) return;
    final addresses =
        await (widget.networkAddressLoader?.call() ?? _loadNetworkAddresses());
    if (mounted) setState(() => _networkAddresses = addresses);
  }

  void _findArduinoPort() {
    try {
      _arduino.refreshConnection();
      final ports = _arduino.availableArduinoPorts;
      setState(() {
        _ports = ports;
        _selectedPort = ports.isEmpty ? null : ports.first;
        _arduinoError = ports.isEmpty
            ? 'Nenhuma porta USB de Arduino encontrada.'
            : null;
        _events.insert(
          0,
          _BridgeEvent(
            _timeNow(),
            ports.isEmpty
                ? 'Pesquisa USB sem resultados'
                : 'Porta Arduino detetada',
            ports.isEmpty ? 'Atenção' : 'OK',
          ),
        );
      });
    } catch (error) {
      setState(() {
        _arduinoError = 'Não foi possível listar as portas: $error';
        _events.insert(
          0,
          _BridgeEvent(_timeNow(), 'Erro ao procurar Arduino', 'Erro'),
        );
      });
    }
  }

  void _connectArduino() {
    final port = _selectedPort;
    if (port == null) return;
    try {
      _arduino.connect(port);
      _emgSubscription ??= _arduino.emgValues.listen(_onEmgValue);
      setState(() {
        _arduinoError = null;
        _events.insert(
          0,
          _BridgeEvent(_timeNow(), 'Arduino ligado por USB', 'OK'),
        );
      });
    } catch (error) {
      setState(() {
        _arduinoError = 'Não foi possível ligar ao Arduino: $error';
        _events.insert(
          0,
          _BridgeEvent(_timeNow(), 'Ligação ao Arduino falhou', 'Erro'),
        );
      });
    }
  }

  @override
  void dispose() {
    _clientStatusSubscription?.cancel();
    _emgSubscription?.cancel();
    unawaited(_server.stop());
    _arduino.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isIPhoneConnected = _iPhoneStatus?.isConnected ?? false;
    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            isRunning: _isRunning,
            isStarting: _isStarting,
            onStart: _startServer,
            showDevices: _showDevices,
            onShowOverview: () => setState(() => _showDevices = false),
            onShowDevices: () => setState(() => _showDevices = true),
            section: _section,
            onSection: (section) => setState(() {
              _section = section;
              _showDevices = section == 'Dispositivos';
            }),
          ),
          Expanded(
            child: SafeArea(
              child: Column(
                children: [
                  _Header(
                    isRunning: _isRunning,
                    port: _isRunning ? _server.port : null,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(28),
                      children: _showDevices
                          ? [
                              _DevicesScreen(
                                arduinoConnected: _arduino.isConnected,
                                port: _arduino.connectedPort,
                                events: _events,
                                onFind: _findArduinoPort,
                                onOpen: () => _sendDemoCommand('open'),
                                onClose: () => _sendDemoCommand('close'),
                              ),
                            ]
                          : _section == 'Sinal EMG'
                          ? [
                              EmgPanel(
                                value: _emgValue,
                                onCommand: _sendDemoCommand,
                              ),
                            ]
                          : _section == 'Câmara'
                          ? [
                              SizedBox(
                                height: 620,
                                child: CameraPage(onPose: _sendPose),
                              ),
                            ]
                          : _section == 'Controlo'
                          ? [
                              const ScreenHeading(
                                'Controlo em direto',
                                'Ajuste e preparação da posição dos cinco dedos.',
                              ),
                              const ManualLayout(),
                            ]
                          : _section == 'Diagnóstico'
                          ? [
                              DiagnosticsLayout(
                                bridgeConnected: _isRunning,
                                arduinoConnected: _arduino.isConnected,
                                emg: _emgValue,
                              ),
                            ]
                          : _section == 'Demonstração'
                          ? [
                              DemonstrationLayout(
                                enabled: _arduino.isConnected,
                                onDemo: _sendDemoCommand,
                              ),
                            ]
                          : _section == 'Definições'
                          ? [const ProfilesLayout()]
                          : _section == 'Registo de eventos'
                          ? [
                              const ScreenHeading(
                                'Registo de eventos',
                                'Acontecimentos da sessão.',
                              ),
                              _EventsCard(events: _events),
                            ]
                          : [
                              Text(
                                'Centro de ligação',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'A ponte entre o iPhone, o computador e a mão biónica.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 24),
                              _SectionCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Percurso dos comandos',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 16),
                                    _CommandRoute(
                                      iPhoneDetail: isIPhoneConnected
                                          ? 'Ligado · ${_iPhoneStatus!.address}'
                                          : _isRunning
                                          ? 'A aguardar ligação'
                                          : 'Ponte indisponível',
                                      iPhoneActive: isIPhoneConnected,
                                      bridgeDetail: _isRunning
                                          ? 'Ponte ativa'
                                          : 'Preparado',
                                      bridgeActive: _isRunning,
                                      arduinoDetail: _arduino.isConnected
                                          ? 'USB ligado'
                                          : 'Não ligado',
                                      arduinoActive: _arduino.isConnected,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  _MetricCard(
                                    label: 'Latência da ponte',
                                    value: _isRunning ? '— ms' : 'A aguardar',
                                    accent: colors.primary,
                                  ),
                                  _MetricCard(
                                    label: 'Comandos recebidos',
                                    value: '0',
                                    accent: colors.primary,
                                  ),
                                  _MetricCard(
                                    label: 'Servos disponíveis',
                                    value: _arduino.isConnected
                                        ? '5 / 5'
                                        : '— / 5',
                                    accent: colors.primary,
                                  ),
                                  _MetricCard(
                                    label: 'Sinal EMG',
                                    value: 'A aguardar',
                                    accent: colors.primary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = constraints.maxWidth >= 880;
                                  final events = _EventsCard(events: _events);
                                  final connection = _ConnectionCard(
                                    ports: _ports,
                                    selectedPort: _selectedPort,
                                    isArduinoConnected: _arduino.isConnected,
                                    connectedPort: _arduino.connectedPort,
                                    error: _arduinoError,
                                    networkAddresses: _networkAddresses,
                                    onFind: _findArduinoPort,
                                    onSelected: (port) =>
                                        setState(() => _selectedPort = port),
                                    onConnect: _connectArduino,
                                  );
                                  if (!wide) {
                                    return Column(
                                      children: [
                                        events,
                                        const SizedBox(height: 16),
                                        connection,
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(flex: 3, child: events),
                                      const SizedBox(width: 16),
                                      Expanded(flex: 2, child: connection),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              _EmergencyCard(),
                            ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.isRunning,
    required this.isStarting,
    required this.onStart,
    required this.showDevices,
    required this.onShowOverview,
    required this.onShowDevices,
    required this.section,
    required this.onSection,
  });

  final bool isRunning;
  final bool isStarting;
  final VoidCallback onStart;
  final bool showDevices;
  final VoidCallback onShowOverview;
  final VoidCallback onShowDevices;
  final String section;
  final ValueChanged<String> onSection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 220,
      color: const Color(0xFF0B3C45),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Text(
                    'B/H',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'BIONIC HAND\nCONTROL',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _SideItem(
                        icon: Icons.hub_outlined,
                        label: 'Visão geral',
                        selected: section == 'Visão geral',
                        onTap: () => onSection('Visão geral'),
                      ),
                      _SideItem(
                        icon: Icons.usb_rounded,
                        label: 'Dispositivos',
                        selected: showDevices,
                        onTap: () => onSection('Dispositivos'),
                      ),
                      _SideItem(
                        icon: Icons.monitor_heart_outlined,
                        label: 'Sinal EMG',
                        selected: section == 'Sinal EMG',
                        onTap: () => onSection('Sinal EMG'),
                      ),
                      _SideItem(
                        icon: Icons.camera_alt_outlined,
                        label: 'Câmara',
                        selected: section == 'Câmara',
                        onTap: () => onSection('Câmara'),
                      ),
                      for (final item in [
                        ('Controlo', Icons.tune),
                        ('Diagnóstico', Icons.fact_check_outlined),
                        ('Demonstração', Icons.school_outlined),
                        ('Registo de eventos', Icons.history),
                      ])
                        _SideItem(
                          icon: item.$2,
                          label: item.$1,
                          selected: section == item.$1,
                          onTap: () => onSection(item.$1),
                        ),
                      _SideItem(
                        icon: Icons.settings_outlined,
                        label: 'Definições',
                        selected: section == 'Definições',
                        onTap: () => onSection('Definições'),
                      ),
                    ],
                  ),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                ),
                onPressed: isRunning || isStarting ? null : onStart,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  isStarting
                      ? 'A iniciar'
                      : isRunning
                      ? 'Ponte ativa'
                      : 'Iniciar ponte',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Modo de segurança ativo',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isRunning, required this.port});

  final bool isRunning;
  final int? port;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = isRunning ? 'Ponte ativa · porta $port' : 'Ponte por iniciar';
    return LayoutBuilder(
      builder: (context, constraints) => Container(
        height: 64,
        color: const Color(0xFF0B3C45),
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Row(
          children: [
            if (constraints.maxWidth >= 650)
              Text(
                'BRIDGE DESKTOP / v0.1.2',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const Spacer(),
            Icon(
              Icons.circle,
              color: isRunning ? const Color(0xFF7BE0B1) : colors.outline,
              size: 10,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DevicesScreen extends StatelessWidget {
  const _DevicesScreen({
    required this.arduinoConnected,
    required this.port,
    required this.events,
    required this.onFind,
    required this.onOpen,
    required this.onClose,
  });
  final bool arduinoConnected;
  final String? port;
  final List<_BridgeEvent> events;
  final VoidCallback onFind;
  final Future<bool> Function() onOpen;
  final Future<bool> Function() onClose;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Dispositivos',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      _SectionCard(
        child: Row(
          children: [
            Icon(Icons.memory_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                arduinoConnected
                    ? 'Arduino Uno · USB ligado em $port'
                    : 'Arduino Uno · não ligado',
              ),
            ),
            OutlinedButton(onPressed: onFind, child: const Text('Procurar')),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _EventsCard(events: events),
      const SizedBox(height: 16),
      _SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Demonstração',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Confirme que a zona de movimento está livre antes de enviar.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              children: [
                _BridgeHoldButton(
                  label: 'Abrir mão',
                  enabled: arduinoConnected,
                  onCommand: onOpen,
                ),
                _BridgeHoldButton(
                  label: 'Fechar mão',
                  enabled: arduinoConnected,
                  onCommand: onClose,
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

class _BridgeHoldButton extends StatelessWidget {
  const _BridgeHoldButton({
    required this.label,
    required this.enabled,
    required this.onCommand,
  });
  final String label;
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label),
      ),
    ),
  );
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF17606B) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteNode extends StatelessWidget {
  const _RouteNode({
    required this.icon,
    required this.title,
    required this.detail,
    required this.active,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 210,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: active
            ? colors.primaryContainer
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 34, color: active ? colors.primary : colors.outline),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _CommandRoute extends StatelessWidget {
  const _CommandRoute({
    required this.iPhoneDetail,
    required this.iPhoneActive,
    required this.bridgeDetail,
    required this.bridgeActive,
    required this.arduinoDetail,
    required this.arduinoActive,
  });

  final String iPhoneDetail;
  final bool iPhoneActive;
  final String bridgeDetail;
  final bool bridgeActive;
  final String arduinoDetail;
  final bool arduinoActive;

  @override
  Widget build(BuildContext context) {
    final nodes = [
      _RouteNode(
        icon: Icons.phone_iphone_rounded,
        title: 'iPhone',
        detail: iPhoneDetail,
        active: iPhoneActive,
      ),
      _RouteNode(
        icon: Icons.desktop_mac_outlined,
        title: 'Computador',
        detail: bridgeDetail,
        active: bridgeActive,
      ),
      _RouteNode(
        icon: Icons.memory_rounded,
        title: 'Arduino Uno',
        detail: arduinoDetail,
        active: arduinoActive,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 860) {
          return Column(
            children: [
              nodes[0],
              _RouteConnector(label: 'Rede local', vertical: true),
              nodes[1],
              _RouteConnector(label: 'USB · 9600 baud', vertical: true),
              nodes[2],
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            nodes[0],
            const Expanded(child: _RouteConnector(label: 'Rede local')),
            nodes[1],
            const Expanded(child: _RouteConnector(label: 'USB · 9600 baud')),
            nodes[2],
          ],
        );
      },
    );
  }
}

class _RouteConnector extends StatelessWidget {
  const _RouteConnector({required this.label, this.vertical = false});

  final String label;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    if (vertical) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Icon(Icons.arrow_downward_rounded, color: color),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Container(height: 1, color: color)),
              Icon(Icons.arrow_forward_rounded, color: color),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: _SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: accent, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventsCard extends StatelessWidget {
  const _EventsCard({required this.events});

  final List<_BridgeEvent> events;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Eventos em tempo real',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              SizedBox(width: 78, child: Text('HORA')),
              Expanded(child: Text('EVENTO')),
              SizedBox(
                width: 54,
                child: Text('ESTADO', textAlign: TextAlign.right),
              ),
            ],
          ),
          const Divider(height: 18),
          for (final event in events.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 78,
                    child: Text(
                      event.time,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      event.message,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    event.status,
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: event.status == 'Erro'
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.ports,
    required this.selectedPort,
    required this.isArduinoConnected,
    required this.connectedPort,
    required this.error,
    required this.networkAddresses,
    required this.onFind,
    required this.onSelected,
    required this.onConnect,
  });

  final List<String> ports;
  final String? selectedPort;
  final bool isArduinoConnected;
  final String? connectedPort;
  final String? error;
  final List<String> networkAddresses;
  final VoidCallback onFind;
  final ValueChanged<String?> onSelected;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Porta série',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Arduino Uno · 9600 baud',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (networkAddresses.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Endereço do Mac',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            for (final address in networkAddresses)
              SelectableText(
                address,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onFind,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Procurar Arduino'),
          ),
          if (ports.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedPort,
              decoration: const InputDecoration(labelText: 'Porta USB'),
              items: ports
                  .map(
                    (port) => DropdownMenuItem(value: port, child: Text(port)),
                  )
                  .toList(),
              onChanged: onSelected,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onConnect,
              child: Text(
                isArduinoConnected ? 'Reconectar Arduino' : 'Ligar Arduino',
              ),
            ),
          ],
          if (isArduinoConnected) ...[
            const SizedBox(height: 12),
            Text(
              'Ligado a $connectedPort',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmergencyCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFB8323A)),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paragem de emergência',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Disponível quando o protocolo seguro do Arduino estiver ativo.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB8323A),
              disabledBackgroundColor: const Color(0xFFB8323A)
                  .withValues(alpha: 0.35),
            ),
            onPressed: null,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('PARAGEM DE EMERGÊNCIA'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : Theme.of(context).colorScheme.surfaceContainerLowest,
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    );
  }
}

class _BridgeEvent {
  const _BridgeEvent(this.time, this.message, this.status);

  final String time;
  final String message;
  final String status;
}
