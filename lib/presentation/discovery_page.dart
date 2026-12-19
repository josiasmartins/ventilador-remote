import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/fan_button.dart';
import '../domain/ir_code.dart';
import 'fan_controller.dart';

/// Testa códigos NEC em sequência. Quando o ventilador reagir (apita ou
/// liga), toque em "Funcionou" para salvar o código no botão escolhido.
///
/// Só acha controles que usam o protocolo NEC padrão; outros protocolos
/// exigem capturar o código do controle original.
class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({super.key, required this.controller});

  final FanController controller;

  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  FanButton _target = FanButton.power;
  final _address = TextEditingController();
  int _perSecond = 4;
  int _addr = 0;
  int _cmd = 0;
  Timer? _timer;
  bool get _running => _timer != null;

  static String _hex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();

  String get _code =>
      '${_hex(_addr)}${_hex(~_addr & 0xFF)}${_hex(_cmd)}${_hex(~_cmd & 0xFF)}';

  int? get _fixedAddress {
    final t = _address.text.trim();
    if (t.isEmpty) return null;
    final v = int.tryParse(t, radix: 16);
    return v != null && v >= 0 && v <= 255 ? v : null;
  }

  void _start() {
    final fixed = _fixedAddress;
    if (fixed != null && _addr != fixed) {
      _addr = fixed;
      _cmd = 0;
    }
    _timer = Timer.periodic(Duration(milliseconds: 1000 ~/ _perSecond), (_) => _step());
    setState(() {});
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() {});
  }

  Future<void> _step() async {
    final code = IrCode.fromNec(_code);
    await widget.controller.ir.send(code, times: 1);
    if (!mounted) return;
    setState(() {
      if (_cmd < 255) {
        _cmd++;
      } else if (_fixedAddress != null) {
        _stop(); // varreu todos os comandos do endereço fixo
      } else if (_addr < 255) {
        _addr++;
        _cmd = 0;
      } else {
        _stop();
      }
    });
  }

  Future<void> _worked() async {
    _stop();
    // O código que acabou de ser enviado é o do passo anterior.
    var a = _addr, c = _cmd - 1;
    if (c < 0) {
      c = 255;
      a = (a - 1).clamp(0, 255);
    }
    final code = '${_hex(a)}${_hex(~a & 0xFF)}${_hex(c)}${_hex(~c & 0xFF)}';
    await widget.controller.setCode(_target, code);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_target.label} salvo: $code (endereço ${_hex(a)})')));
    _address.text = _hex(a);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Descobrir códigos')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Aponte o celular para o ventilador (ele deve estar ligado na tomada). '
              'O app testa códigos NEC um a um. Quando ele reagir, toque em "Funcionou".',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<FanButton>(
              initialValue: _target,
              decoration: const InputDecoration(
                  labelText: 'Botão a descobrir', border: OutlineInputBorder()),
              items: [
                for (final b in FanButton.values)
                  DropdownMenuItem(value: b, child: Text(b.label)),
              ],
              onChanged: _running ? null : (v) => setState(() => _target = v!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _address,
              enabled: !_running,
              decoration: const InputDecoration(
                labelText: 'Endereço fixo (hex, opcional)',
                helperText: 'Depois de achar o Ligar, o endereço é preenchido '
                    'e os outros botões levam só ~1 minuto.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Velocidade:'),
                Expanded(
                  child: Slider(
                    min: 1,
                    max: 8,
                    divisions: 7,
                    label: '$_perSecond/s',
                    value: _perSecond.toDouble(),
                    onChanged: _running ? null : (v) => setState(() => _perSecond = v.round()),
                  ),
                ),
                Text('$_perSecond/s'),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Text('Testando: $_code',
                  style: Theme.of(context).textTheme.headlineSmall),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text('endereço ${_hex(_addr)} · comando ${_hex(_cmd)}',
                  style: const TextStyle(color: Colors.white54)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _running ? _stop : _start,
                    icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                    label: Text(_running ? 'Pausar' : 'Iniciar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _running ? _worked : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Funcionou'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}