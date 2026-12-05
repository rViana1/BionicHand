import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'hand_tracking.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key, required this.onPose});
  final Future<bool> Function(List<int>) onPose;
  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  static const _channel = MethodChannel('bionic/hand_camera');
  final _tracker = HandTracking();
  Timer? _timer;
  List<Map<String, dynamic>> _cameras = [];
  String? _selected;
  Uint8List? _jpeg;
  List<int>? _angles;
  bool _enabled = false, _busy = false, _loading = false, _absent = false;
  bool _sending = false;
  double? _timestamp;
  DateTime _lastFrame = DateTime.now();
  String _status = 'A iniciar câmara…';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  Future<void> _open() async {
    _timer?.cancel();
    _enabled = false;
    setState(() => _loading = true);
    try {
      await _channel.invokeMethod('start', {'id': _selected});
      final cameras = await _channel.invokeListMethod<dynamic>('cameras') ?? [];
      _cameras = cameras
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
      _selected ??= _cameras.isEmpty ? null : _cameras.first['id'] as String;
      if (!mounted) {
        await _channel.invokeMethod('stop');
        return;
      }
      _tracker.reset();
      _timestamp = null;
      setState(() => _status = 'Mostre a mão à câmara.');
      _timer = Timer.periodic(
        const Duration(milliseconds: 120),
        (_) => _poll(),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'Não foi possível abrir a câmara: $e');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _send(List<int> angles) async {
    if (_sending) return;
    _sending = true;
    try {
      final accepted = await widget.onPose(angles);
      if (!mounted) return;
      if (accepted) {
        _tracker.accepted(angles);
      } else {
        setState(() {
          _enabled = false;
          _status = 'Comando recusado. Verifique a bridge e o Arduino.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _enabled = false;
          _status = 'Falha no envio: $e';
        });
      }
    } finally {
      _sending = false;
    }
  }

  Future<void> _poll() async {
    if (_busy) return;
    _busy = true;
    try {
      final frame = await _channel.invokeMapMethod<String, dynamic>('frame');
      if (!mounted || frame == null) return;
      final stamp = (frame['timestamp'] as num?)?.toDouble();
      if (stamp == null || stamp == _timestamp) {
        if (_enabled && DateTime.now().difference(_lastFrame).inSeconds >= 2) {
          setState(() {
            _enabled = false;
            _status = 'Captura interrompida. Controlo desativado.';
          });
        }
        return;
      }
      _lastFrame = DateTime.now();
      _timestamp = stamp;
      final raw = frame['points'] as List? ?? [];
      final detected = raw.length == 21 && frame['error'] == null;
      final angles = detected
          ? _tracker.positions(
              raw
                  .map(
                    (p) =>
                        (p as List).map((v) => (v as num).toDouble()).toList(),
                  )
                  .toList(),
            )
          : null;
      setState(() {
        _jpeg = frame['jpeg'] as Uint8List?;
        _angles = angles;
        _status = frame['error'] != null
            ? 'Falha de deteção: ${frame['error']}'
            : detected
            ? 'Mão detetada'
            : 'Mão não detetada';
      });
      if (!detected) {
        if (_enabled && !_absent) await _send([0, 0, 0, 0, 0]);
        _absent = true;
        _tracker.reset();
      } else {
        _absent = false;
        if (_enabled && _tracker.shouldSend(angles!)) await _send(angles);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _enabled = false;
          _status = 'Erro de captura: $e';
        });
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _pause() async {
    _timer?.cancel();
    _enabled = false;
    _tracker.reset();
    await _channel.invokeMethod('stop');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _pause();
    }
    if (state == AppLifecycleState.resumed) _open();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _channel.invokeMethod('stop');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Controlo por câmara')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          if (_cameras.isNotEmpty)
            DropdownButton<String>(
              isExpanded: true,
              value: _selected,
              items: _cameras
                  .map(
                    (c) => DropdownMenuItem(
                      value: c['id'] as String,
                      child: Text(c['name'] as String),
                    ),
                  )
                  .toList(),
              onChanged: _loading
                  ? null
                  : (v) {
                      _selected = v;
                      _enabled = false;
                      _open();
                    },
            ),
          Expanded(
            child: Center(
              child: _jpeg == null
                  ? (_loading
                        ? const CircularProgressIndicator()
                        : const Icon(Icons.camera_alt_outlined, size: 64))
                  : Image.memory(
                      _jpeg!,
                      gaplessPlayback: true,
                      fit: BoxFit.contain,
                    ),
            ),
          ),
          Text(_status),
          if (_angles != null)
            Text(
              'Polegar · Indicador · Médio · Anelar · Mindinho\n${_angles!.join('°   ')}°',
              textAlign: TextAlign.center,
            ),
          SwitchListTile(
            title: const Text('Enviar movimentos à mão'),
            subtitle: const Text(
              'Mantenha a zona livre. Ao perder a mão, envia abertura.',
            ),
            value: _enabled,
            onChanged: _loading
                ? null
                : (v) {
                    setState(() {
                      _enabled = v;
                      _tracker.reset();
                      _absent = false;
                    });
                  },
          ),
          TextButton(
            onPressed: _loading ? null : _open,
            child: const Text('Reabrir câmara'),
          ),
        ],
      ),
    ),
  );
}
