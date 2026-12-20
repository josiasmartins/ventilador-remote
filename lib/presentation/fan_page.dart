import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../domain/fan_button.dart';
import 'detect_page.dart';
import 'setup_page.dart';
import 'fan_controller.dart';
import 'widgets/code_sheet.dart';
import 'widgets/fan_key.dart';

class FanPage extends StatefulWidget {
  const FanPage({super.key});

  @override
  State<FanPage> createState() => _FanPageState();
}

class _FanPageState extends State<FanPage> {
  final _c = FanController();

  @override
  void initState() {
    super.initState();
    _c.load();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Segurar o botão: refaz a busca só dele (~20 s) se o controle já foi
  /// detectado; senão abre a tela de colar código.
  void _reSearch(FanButton b) {
    final addr = _c.necAddress;
    if (addr == null) return _configure(b);
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            SetupPage(controller: _c, buttons: [b], fixedAddress: addr)));
  }

  void _configure(FanButton b) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (_) => CodeSheet(controller: _c, button: b),
      );

  void _openSetup() => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DetectPage(controller: _c)));

  FanKey _key(FanButton b, {bool big = false, String? label}) => FanKey(
        button: b,
        label: label,
        configured: _c.isSet(b),
        big: big,
        onTap: () async {
          if (await _c.press(b)) return;
          if (!mounted) return;
          final addr = _c.necAddress;
          if (addr == null) {
            _openSetup();
          } else {
            // Controle já detectado: só falta achar este botão (~20 s).
            await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => SetupPage(
                    controller: _c, buttons: [b], fixedAddress: addr)));
          }
        },
        onLongPress: () => _reSearch(b),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Ventilador Arno'),
          actions: [
            IconButton(
              tooltip: 'Configurar ventilador',
              icon: const Icon(Icons.tune),
              onPressed: _openSetup,
            ),
          ],
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _c,
            builder: (context, _) {
              final notice = _c.notice;
              if (notice != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || _c.notice == null) return;
                  _c.notice = null;
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(notice)));
                });
              }
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (!_c.hasEmitter)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Este celular não tem emissor infravermelho, '
                            'então não consegue controlar o ventilador.'),
                      ),
                    ),
                  if (_c.loaded && !_c.isReady)
                    Card(
                      color: AppColors.surfaceHigh,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Toque em Configurar e o app descobre sozinho o seu ventilador (cerca de 2 minutos, só uma vez).',
                                style: TextStyle(fontSize: 16)),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: FilledButton(
                                onPressed: _openSetup,
                                child: const Text('Configurar'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Center(child: _key(FanButton.power, big: true)),
                  const SizedBox(height: 32),
                  if (_c.profile != null && !_c.isSet(FanButton.speedDown))
                    // Este controle tem um único botão que troca a velocidade.
                    Center(child: _key(FanButton.speedUp, label: 'Velocidade (troca)'))
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _key(FanButton.speedDown),
                        const Text('Velocidade',
                            style: TextStyle(color: Colors.white54)),
                        _key(FanButton.speedUp),
                      ],
                    ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _key(FanButton.oscillate),
                      _key(FanButton.mode),
                      _key(FanButton.timer),
                    ],
                  ),
                  const SizedBox(height: 32),
                  if (_c.profile != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('Controle detectado: ${_c.profile!.name}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white54)),
                    ),
                  const Text(
                    'Ponto verde = botão configurado. Segure um botão para procurar o código dele de novo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38),
                  ),
                ],
              );
            },
          ),
        ),
      );
}