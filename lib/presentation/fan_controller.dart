import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/code_storage.dart';
import '../data/ir_transmitter.dart';
import '../domain/fan_button.dart';
import '../domain/ir_code.dart';

/// Estado da tela: códigos salvos e envio pelo infravermelho.
class FanController extends ChangeNotifier {
  FanController({CodeStorage? storage, IrTransmitter? ir})
      : _storage = storage ?? CodeStorage(),
        ir = ir ?? IrTransmitter();

  final CodeStorage _storage;
  final IrTransmitter ir;
  Map<FanButton, String> codes = {};
  bool hasEmitter = true;
  String? notice;

  bool isSet(FanButton b) => codes.containsKey(b);

  Future<void> load() async {
    codes = await _storage.load();
    hasEmitter = await ir.hasEmitter();
    notifyListeners();
  }

  /// Salva o texto do código; devolve false se o formato for inválido.
  Future<bool> setCode(FanButton b, String text) async {
    if (text.trim().isEmpty) {
      codes = {...codes}..remove(b);
    } else if (IrCode.parse(text) == null) {
      return false;
    } else {
      codes = {...codes, b: text.trim()};
    }
    await _storage.save(codes);
    notifyListeners();
    return true;
  }

  Future<void> press(FanButton b) async {
    final text = codes[b];
    final code = text == null ? null : IrCode.parse(text);
    if (code == null) {
      notice = '${b.label}: ainda sem código. Segure o botão para configurar.';
      notifyListeners();
      return;
    }
    if (!hasEmitter) {
      notice = 'Este celular não tem emissor infravermelho.';
      notifyListeners();
      return;
    }
    HapticFeedback.lightImpact();
    await ir.send(code);
  }
}