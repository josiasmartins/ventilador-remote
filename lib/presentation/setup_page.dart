import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/theme.dart';
import '../domain/fan_button.dart';
import '../domain/ir_code.dart';
import 'fan_controller.dart';

enum _Phase { intro, scanning, refining, done }

/// Configuração guiada: o app testa códigos NEC; quando o ventilador reage,
/// o usuário toca em FUNCIONOU e confirma. Um botão por vez, sem colar nada.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.controller, this.buttons, this.fixedAddress});

  final FanController controller;

  /// Só estes botões (padrão: todos).
  final List<FanButton>? buttons;

  /// Endereço NEC já conhecido (do modelo detectado): busca só 256 comandos.
  final int? fixedAddress;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  static const _perSecond = 10;
  List<FanButton> get _steps => widget.buttons ?? FanButton.values;
  static const _lag = 4; // códigos de atraso entre o ventilador reagir e o toque

  _Phase _phase = _Phase.intro;
  int _step = 0;
  int _index = 0; // próximo candidato a enviar
  int _refine = 0; // candidato em teste na confirmação
  int? _fixedAddress; // depois do primeiro botão, o endereço é conhecido
  List<int> _commands = [];
  Timer? _timer;
  bool _lastNotFound = false;

  FanButton get _button => _steps[_step];
  int get _total => _fixedAddress == null ? 65536 : _commands.length;
  bool get _running => _timer != null;

  /// Ordem da busca: primeiro comandos 0-63 de todos os endereços (os mais
  /// comuns em controles de ventilador), depois o resto.
  (int, int) _candidate(int i) {
    if (_fixedAddress != null) return (_fixedAddress!, _commands[i]);
    if (i < 16384) return (i ~/ 64, i % 64);
    final j = i - 16384;
    return (j ~/ 192, 64 + j % 192);
  }

  static String _hex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();

  /// Quadro NEC; com endereço fixo (modelo detectado) usa o formato de 48 bits
  /// do controle: o par comando/inverso é enviado duas vezes.
  String _codeText(int a, int c) {
    final cc = '${_hex(c)}${_hex(~c & 0xFF)}';
    return '${_hex(a)}${_hex(~a & 0xFF)}$cc${widget.fixedAddress != null ? cc : ''}';
  }

  Future<void> _send(int i) async {
    final (a, c) = _candidate(i);
    await widget.controller.ir.send(IrCode.fromNec(_codeText(a, c)));
  }

  void _start() {
    WakelockPlus.enable();
    _lastNotFound = false;
    _timer = Timer.periodic(const Duration(milliseconds: 1000 ~/ _perSecond), (_) async {
      if (_index >= _total) {
        _stop();
        setState(() => _lastNotFound = true);
        return;
      }
      final i = _index++;
      await _send(i);
      if (mounted) setState(() {});
    });
    setState(() => _phase = _Phase.scanning);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    WakelockPlus.disable();
    if (mounted) setState(() {});
  }

  void _worked() {
    _stop();
    _refine = (_index - 1 - _lag).clamp(0, _total - 1);
    setState(() => _phase = _Phase.refining);
    _send(_refine);
  }

  void _move(int delta) {
    _refine = (_refine + delta).clamp(0, _total - 1);
    setState(() {});
    _send(_refine);
  }

  Future<void> _confirm() async {
    final (a, c) = _candidate(_refine);
    await widget.controller.setCode(_button, _codeText(a, c));
    if (_fixedAddress == null) {
      _fixedAddress = a;
    }
    _buildCommands();
    _next();
  }

  void _next() {
    if (_step + 1 >= _steps.length) {
      setState(() => _phase = _Phase.done);
      return;
    }
    setState(() {
      _step++;
      _index = 0;
      _lastNotFound = false;
      _phase = _Phase.scanning;
    });
  }

  /// Comandos a testar com endereço fixo: sem os que já são de outros botões,
  /// começando pelos que seguem o padrão deste controle (dois últimos bits 11).
  void _buildCommands() {
    final used = widget.controller.knownCommands();
    _commands = [for (var c = 0; c < 256; c++) if (!used.contains(c)) c]
      ..sort((a, b) {
        final pa = (a & 3) == 3 ? 0 : 1, pb = (b & 3) == 3 ? 0 : 1;
        return pa != pb ? pa - pb : a - b;
      });
  }

  @override
  void initState() {
    super.initState();
    _fixedAddress = widget.fixedAddress;
    if (_fixedAddress != null) {
      _buildCommands();
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Configurar ventilador')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: switch (_phase) {
              _Phase.intro => _intro(),
              _Phase.scanning => _scanning(),
              _Phase.refining => _refining(),
              _Phase.done => _done(),
            },
          ),
        ),
      );

  Widget _intro() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.air, size: 72, color: AppColors.primary),
          const SizedBox(height: 24),
          Text('Vamos ensinar o app', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          const Text(
            '1. Ligue o ventilador na tomada e deixe-o à vista.\n'
            '2. Aponte a borda de cima do celular para ele, a 1 metro.\n'
            '3. Toque em Iniciar. O app envia sinais sem parar. Quando o '
            'ventilador reagir (apitar, ligar, mudar), toque no botão grande.\n\n'
            'O primeiro botão pode levar de alguns minutos até cerca de 30 minutos. '
            'Os outros levam menos de 1 minuto cada. A tela fica ligada durante a busca.',
            style: TextStyle(height: 1.5, color: Colors.white70),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(onPressed: _start, child: const Text('Iniciar')),
          ),
        ],
      );

  Widget _scanning() {
    final progress = _index / _total;
    final remaining = Duration(seconds: ((_total - _index) / _perSecond).round());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Passo ${_step + 1} de ${_steps.length}',
            style: const TextStyle(color: Colors.white54)),
        const SizedBox(height: 4),
        Text(_button.label, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          _fixedAddress == null
              ? 'Toque no botão grande quando o ventilador ligar ou apitar.'
              : 'Toque no botão grande quando "${_button.label}" acontecer no ventilador.',
          style: const TextStyle(color: Colors.white70),
        ),
        if (_lastNotFound)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Acabei de testar tudo e nada reagiu. Pule este botão ou '
                'tente de novo mais perto do ventilador.',
                style: TextStyle(color: Colors.amber)),
          ),
        const Spacer(),
        LinearProgressIndicator(value: progress),
        const SizedBox(height: 8),
        Text('${(progress * 100).toStringAsFixed(1)}% · faltam cerca de ${_fmt(remaining)}',
            style: const TextStyle(color: Colors.white54)),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 120,
          child: FilledButton(
            onPressed: _index > 0 ? _worked : null,
            style: FilledButton.styleFrom(
                textStyle: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            child: const Text('FUNCIONOU!'),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _running ? _stop : _start,
                child: Text(_running ? 'Pausar' : (_index == 0 ? 'Iniciar' : 'Continuar')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  _stop();
                  if (widget.buttons != null && _step + 1 >= _steps.length) {
                    Navigator.pop(context);
                  } else {
                    _next();
                  }
                },
                child: const Text('Pular botão'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _refining() {
    final (a, c) = _candidate(_refine);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_button.label, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        const Text(
          'Você tocou um pouco depois da reação, então o código certo está '
          'perto. Use as setas até o ventilador reagir toda vez que o app enviar.',
          style: TextStyle(color: Colors.white70),
        ),
        const Spacer(),
        Center(
          child: Text(_codeText(a, c), style: Theme.of(context).textTheme.displaySmall),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 64,
                child: FilledButton.tonalIcon(
                  onPressed: () => _move(-1),
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('Anterior'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 64,
                child: FilledButton.tonalIcon(
                  onPressed: () => _send(_refine),
                  icon: const Icon(Icons.replay),
                  label: const Text('Enviar'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 64,
                child: FilledButton.tonalIcon(
                  onPressed: () => _move(1),
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Próximo'),
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 64,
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
              setState(() => _phase = _Phase.scanning);
              _start();
            },
            child: const Text('Não era, continuar procurando'),
          ),
        ),
      ],
    );
  }

  Widget _done() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 96, color: Colors.greenAccent),
          const SizedBox(height: 24),
          Text('Pronto!', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text('Os botões configurados já funcionam na tela inicial.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Usar o ventilador'),
            ),
          ),
        ],
      );

  static String _fmt(Duration d) =>
      d.inMinutes >= 1 ? '${d.inMinutes} min' : '${d.inSeconds} s';
}