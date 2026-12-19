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

  /// Decodifica NEC (32 bits, LSB primeiro): (endereço, comando) ou null.
  static (int, int)? decodeNec(IrCode code) {
    final p = code.pattern;
    if (p.length < 66 || p[0] < 7000 || p[0] > 11000) return null;
    final bits = [for (var i = 0; i < 32; i++) p[3 + i * 2] > 1000 ? 1 : 0];
    int byte(int k) => [for (var j = 0; j < 8; j++) bits[k * 8 + j] << j].reduce((a, b) => a | b);
    if ((byte(0) ^ byte(1)) != 255 || (byte(2) ^ byte(3)) != 255) return null;
    return (byte(0), byte(2));
  }

  /// Endereço NEC do controle atual (modelo detectado ou códigos salvos).
  int? get necAddress {
    for (final b in FanButton.values) {
      final c = codeFor(b);
      final d = c == null ? null : decodeNec(c);
      if (d != null) return d.$1;
    }
    return null;
  }

  /// Comandos NEC já usados pelos botões configurados.
  Set<int> knownCommands() => {
        for (final b in FanButton.values)
          if (codeFor(b) case final c? when decodeNec(c) != null) decodeNec(c)!.$2,
      };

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