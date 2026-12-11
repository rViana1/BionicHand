import 'dart:async';

import 'package:flutter/material.dart';

class EmgPanel extends StatefulWidget {
  const EmgPanel({super.key, required this.value, required this.onCommand});
  final int? value;
  final Future<bool> Function(String) onCommand;
  @override
  State<EmgPanel> createState() => _EmgPanelState();
}

class _EmgPanelState extends State<EmgPanel> {
  final List<int> _samples = [];
  Timer? _timer;
  Timer? _stale;
  int _stage = 0;
  double? _rest;
  double? _peak;
  bool _enabled = false;
  bool _busy = false;
  bool _closed = false;
  bool _fresh = false;
  String _message = 'Calibre em repouso e depois em contração.';
  @override
  void didUpdateWidget(covariant EmgPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == null) {
      _enabled = false;
      _fresh = false;
      return;
    }
    _fresh = true;
    _stale?.cancel();
    _stale = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _fresh = false;
          _enabled = false;
          _message = 'Sinal interrompido. Controlo desativado.';
        });
      }
    });
    if (_stage == 1 || _stage == 3) _samples.add(widget.value!);
    if (_enabled && !_busy && _rest != null && _peak != null) {
      final level = (widget.value! - _rest!) / (_peak! - _rest!);
      if (!_closed && level >= .6) {
        _command(true);
      } else if (_closed && level <= .3) {
        _command(false);
      }
    }
  }

  Future<void> _command(bool close) async {
    _busy = true;
    final accepted = await widget.onCommand(close ? 'close' : 'open');
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (accepted) {
        _closed = close;
      } else {
        _enabled = false;
        _message = 'Comando recusado. Verifique a ligação ao Arduino.';
      }
    });
  }

  void _capture() {
    _samples.clear();
    setState(() {
      _enabled = false;
      _stage = _stage == 2 ? 3 : 1;
      _message = _stage == 1
          ? 'Relaxe o músculo durante 3 segundos…'
          : 'Contraia o músculo durante 3 segundos…';
    });
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        if (!_fresh || _samples.length < 10) {
          _stage = 0;
          _message = 'Amostras insuficientes. Verifique o sinal e repita.';
          return;
        }
        final mean = _samples.reduce((a, b) => a + b) / _samples.length;
        if (_stage == 1) {
          _rest = mean;
          _stage = 2;
          _message = 'Repouso recolhido. Prepare uma contração confortável.';
        } else {
          _peak = mean;
          if (_peak! - _rest! < 20 || _peak! >= 1010) {
            _stage = 0;
            _peak = null;
            _message =
                'Sinal insuficiente ou saturado. Ajuste os elétrodos e repita.';
          } else {
            _stage = 4;
            _message = 'Calibração concluída para esta sessão.';
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stale?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    return Card(
      elevation: 0,
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1B3038)
          : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('MyoWare · A0', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(
              value == null || !_fresh
                  ? 'A aguardar sinal'
                  : '$value / 1023 ADC · ${(value * 5 / 1023).toStringAsFixed(2)} V',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: (value ?? 0) / 1023),
            const SizedBox(height: 24),
            Text(
              'Calibração EMG',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: Icon(
                    _stage >= 2
                        ? Icons.check_circle_outline
                        : Icons.radio_button_unchecked,
                    size: 18,
                  ),
                  label: const Text('1. Repouso'),
                ),
                Chip(
                  avatar: Icon(
                    _stage == 4
                        ? Icons.check_circle_outline
                        : Icons.monitor_heart_outlined,
                    size: 18,
                  ),
                  label: const Text('2. Contração'),
                ),
                Chip(
                  avatar: Icon(
                    _stage == 4
                        ? Icons.check_circle_outline
                        : Icons.pending_outlined,
                    size: 18,
                  ),
                  label: const Text('3. Validação'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_message),
            if (_rest != null)
              Text('Repouso: ${_rest!.toStringAsFixed(0)} ADC'),
            if (_peak != null)
              Text('Contração: ${_peak!.toStringAsFixed(0)} ADC'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: value != null && _stage != 1 && _stage != 3
                  ? _capture
                  : null,
              child: Text(
                _stage == 2 ? 'Recolher contração' : 'Recolher repouso',
              ),
            ),
            if (_stage == 1 || _stage == 3)
              const Padding(
                padding: EdgeInsets.all(12),
                child: LinearProgressIndicator(),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Controlar mão por EMG'),
              subtitle: const Text(
                'Contração fecha; relaxamento abre. Mantenha a zona livre.',
              ),
              value: _enabled,
              onChanged: _stage == 4 && _fresh
                  ? (v) => setState(() => _enabled = v)
                  : null,
            ),
            if (_enabled)
              Text(
                _busy
                    ? 'A enviar comando…'
                    : _closed
                    ? 'Último comando: fechar'
                    : 'À espera de contração',
              ),
          ],
        ),
      ),
    );
  }
}
