import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../domain/fan_button.dart';
import '../domain/fan_profile.dart';
import 'fan_controller.dart';
import 'setup_page.dart';

/// Detecção automática: testa o "Ligar" de cada controle conhecido, um por
/// segundo. Quando o ventilador reagir, é só tocar em FUNCIONOU.
class DetectPage extends StatefulWidget {
  const DetectPage({super.key, required this.controller});

  final FanController controller;

  @override
  State<DetectPage> createState() => _DetectPageState();
}

class _DetectPageState extends State<DetectPage> {
  static const _lag = 1; // controles testados entre a reação e o toque

  List<FanProfile> _profiles = [];
  int _index = 0;
  int _refine = 0;
  bool _refining = false;
  bool _exhausted = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _profiles = await widget.controller.library.all();
    if (!mounted) return;
    setState(() {});
    _start();
  }

  Future<void> _send(int i) => widget.controller.ir
      .send(_profiles[i].codeFor(FanButton.power)!);

  void _start() {
    WakelockPlus.enable();
    setState(() => _exhausted = false);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_index >= _profiles.length) {
        _stop();
        setState(() => _exhausted = true);
        return;
      }
      await _send(_index++);
      if (mounted) setState(() {});
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    WakelockPlus.disable();
  }

  void _worked() {
    _stop();
    _refine = (_index - 1 - _lag).clamp(0, _profiles.length - 1);
    setState(() => _refining = true);
    _send(_refine);
  }

  void _move(int d) {
    _refine = (_refine + d).clamp(0, _profiles.length - 1);
    setState(() {});
    _send(_refine);
  }

  Future<void> _confirm() async {
    await widget.controller.setProfile(_profiles[_refine]);
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detectando ventilador')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _profiles.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _refining
                    ? _confirmView()
                    : _scanView(),
          ),
        ),
      );

  Widget _scanView() {
    final progress = _index / _profiles.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Aponte o celular para o ventilador (ligado na tomada).\n'
          'Quando ele ligar, apitar ou mudar, toque no botão grande.',
          style: TextStyle(fontSize: 16, height: 1.4),
        ),
        if (!widget.controller.hasEmitter)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Este celular não tem emissor infravermelho, então o ventilador '
                'não vai reagir.',
                style: TextStyle(color: Colors.amber)),
          ),
        const Spacer(),
        if (_exhausted) ...[
          const Text('Testei todos os controles conhecidos e nenhum reagiu.',
              style: TextStyle(color: Colors.amber)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => SetupPage(controller: widget.controller))),
            child: const Text('Busca avançada (demora mais)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: () {
                _index = 0;
                _start();
              },
              child: const Text('Tentar de novo')),
        ] else ...[
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 8),
          Text('Testando ${_index.clamp(0, _profiles.length)} de ${_profiles.length}',
              style: const TextStyle(color: Colors.white54)),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 140,
          child: FilledButton(
            onPressed: _index > 0 ? _worked : null,
            style: FilledButton.styleFrom(
                textStyle: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            child: const Text('FUNCIONOU!'),
          ),
        ),
      ],
    );
  }

  Widget _confirmView() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enviei o sinal de novo. O ventilador reagiu?\n'
            'Se não, use as setas para testar os controles vizinhos.',
            style: TextStyle(fontSize: 16, height: 1.4),
          ),
          const Spacer(),
          Center(
            child: Text('${_refine + 1} / ${_profiles.length}',
                style: Theme.of(context).textTheme.headlineMedium),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              for (final (label, icon, fn) in [
                ('Anterior', Icons.chevron_left, () => _move(-1)),
                ('Enviar', Icons.replay, () => _send(_refine)),
                ('Próximo', Icons.chevron_right, () => _move(1)),
              ]) ...[
                Expanded(
                  child: SizedBox(
                    height: 64,
                    child: FilledButton.tonalIcon(
                        onPressed: fn,
                        icon: Icon(icon),
                        label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))),
                  ),
                ),
                if (label != 'Próximo') const SizedBox(width: 12),
              ],
            ],
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 72,
            child: FilledButton(
              onPressed: _confirm,
              child: const Text('É esse! Salvar', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                setState(() => _refining = false);
                _start();
              },
              child: const Text('Não era, continuar procurando'),
            ),
          ),
        ],
      );
}