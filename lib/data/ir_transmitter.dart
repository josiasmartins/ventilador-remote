import 'package:flutter/services.dart';

import '../domain/ir_code.dart';

/// Emissor infravermelho do celular.
class IrTransmitter {
  static const _channel = MethodChannel('ventilador/ir');

  Future<bool> hasEmitter() async {
    try {
      return await _channel.invokeMethod<bool>('hasEmitter') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Envia o código [times] vezes seguidas (o controle original repete o quadro).
  Future<void> send(IrCode code, {int times = 1}) {
    final p = <int>[...code.pattern];
    for (var i = 1; i < times; i++) {
      p
        ..add(40000)
        ..addAll(code.pattern);
    }
    return _channel
        .invokeMethod<void>('transmit', {'frequency': code.frequency, 'pattern': p})
        .catchError((Object _) {}); // sem emissor: o aviso aparece na tela
  }
}