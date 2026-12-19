import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/code_storage.dart';
import '../data/ir_transmitter.dart';
import '../data/profile_library.dart';
import '../domain/fan_button.dart';
import '../domain/fan_profile.dart';
import '../domain/ir_code.dart';

/// Estado da tela: modelo de controle detectado, códigos manuais e envio por IR.
class FanController extends ChangeNotifier {
  FanController({CodeStorage? storage, IrTransmitter? ir, ProfileLibrary? library})
      : _storage = storage ?? CodeStorage(),
        ir = ir ?? IrTransmitter(),
        library = library ?? ProfileLibrary();

  final CodeStorage _storage;
  final IrTransmitter ir;
  final ProfileLibrary library;

  /// Códigos colados à mão (têm prioridade sobre o modelo detectado).
  Map<FanButton, String> codes = {};
  FanProfile? profile;
  bool hasEmitter = true;
  bool loaded = false;
  String? notice;

  bool isSet(FanButton b) => codes.containsKey(b) || (profile?.has(b) ?? false);

  /// Já sabe controlar o ventilador (por modelo detectado ou código colado).
  bool get isReady => isSet(FanButton.power);

  Future<void> load() async {
    codes = await _storage.load();
    profile = await library.byName(await _storage.loadProfile());
    hasEmitter = await ir.hasEmitter();
    loaded = true;
    notifyListeners();
  }

  Future<void> setProfile(FanProfile p) async {
    profile = p;
    await _storage.saveProfile(p.name);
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

  IrCode? codeFor(FanButton b) {
    final text = codes[b];
    if (text != null) return IrCode.parse(text);
    return profile?.codeFor(b);
  }

  /// Envia o botão. Devolve false se ainda não há código (precisa configurar).
  Future<bool> press(FanButton b) async {
    final code = codeFor(b);
    if (code == null) return false;
    if (!hasEmitter) {
      notice = 'Este celular não tem emissor infravermelho.';
      notifyListeners();
      return true;
    }
    HapticFeedback.lightImpact();
    await ir.send(code);
    return true;
  }
}