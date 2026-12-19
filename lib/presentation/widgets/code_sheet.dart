import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/fan_button.dart';
import '../fan_controller.dart';

/// Colar e testar o código IR de um botão.
class CodeSheet extends StatefulWidget {
  const CodeSheet({super.key, required this.controller, required this.button});

  final FanController controller;
  final FanButton button;

  @override
  State<CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends State<CodeSheet> {
  late final _text =
      TextEditingController(text: widget.controller.codes[widget.button] ?? '');
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await widget.controller.setCode(widget.button, _text.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = 'Formato não reconhecido.');
    }
  }

  Future<void> _test() async {
    final ok = await widget.controller.setCode(widget.button, _text.text);
    if (!ok) {
      setState(() => _error = 'Formato não reconhecido.');
      return;
    }
    setState(() => _error = null);
    await widget.controller.press(widget.button);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.button.label,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text(
              'Cole o código do botão. Formatos aceitos:\n'
              '• NEC: 8 dígitos hex, ex. 00FF18E7\n'
              '• Pronto: 0000 006D 0022 ...\n'
              '• Bruto: 38000: 9000 4500 560 560 ...',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'Código IR',
                errorText: _error,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.paste),
                  onPressed: () async {
                    final d = await Clipboard.getData('text/plain');
                    if (d?.text != null) _text.text = d!.text!;
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: _test, child: const Text('Testar'))),
                const SizedBox(width: 12),
                Expanded(
                    child: FilledButton(
                        onPressed: _save, child: const Text('Salvar'))),
              ],
            ),
          ],
        ),
      );
}