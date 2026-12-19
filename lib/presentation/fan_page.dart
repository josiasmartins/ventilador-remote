import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../domain/fan_button.dart';
import 'discovery_page.dart';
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

  void _configure(FanButton b) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (_) => CodeSheet(controller: _c, button: b),
      );

  FanKey _key(FanButton b, {bool big = false}) => FanKey(
        button: b,
        configured: _c.isSet(b),
        big: big,
        onTap: () => _c.press(b),
        onLongPress: () => _configure(b),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Ventilador Arno'),
          actions: [
            IconButton(
              tooltip: 'Descobrir códigos',
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => DiscoveryPage(controller: _c))),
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
                  const SizedBox(height: 12),
                  Center(child: _key(FanButton.power, big: true)),
                  const SizedBox(height: 32),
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
                  const Text(
                    'Segure um botão para colar o código do controle original. '
                    'O ponto verde mostra os botões já configurados.',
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