import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});
  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _index = 0;
  String? _error;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  Future<void> _open() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final old = _controller;
      _controller = null;
      await old?.dispose();
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw StateError('Nenhuma câmara disponível.');
      final controller = CameraController(
        _cameras[_index % _cameras.length],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
    } catch (error) {
      _error =
          'Não foi possível abrir a câmara. Verifique a permissão nas Definições. ($error)';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      final old = _controller;
      _controller = null;
      old?.dispose();
    }
    if (state == AppLifecycleState.resumed) _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Câmara'),
      actions: [
        IconButton(
          onPressed: _loading
              ? null
              : () {
                  _index++;
                  _open();
                },
          icon: const Icon(Icons.cameraswitch_outlined),
        ),
      ],
    ),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : _error != null
                  ? Text(_error!)
                  : _controller?.value.isInitialized == true
                  ? CameraPreview(_controller!)
                  : const Text('Câmara em pausa'),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Pré-visualização local · sem gravação. A imagem não envia comandos à mão.',
          ),
          if (_error != null)
            FilledButton(
              onPressed: _open,
              child: const Text('Tentar novamente'),
            ),
        ],
      ),
    ),
  );
}
