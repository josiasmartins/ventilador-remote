import 'fan_button.dart';
import 'ir_code.dart';

/// Conjunto de códigos de um modelo de controle (vindo do banco Flipper-IRDB).
class FanProfile {
  const FanProfile(this.name, this.frequency, this.patterns);

  factory FanProfile.fromJson(Map<String, dynamic> j) => FanProfile(
        j['n'] as String,
        j['f'] as int,
        {
          for (final b in FanButton.values)
            if ((j['b'] as Map<String, dynamic>)[b.name] is List)
              b: [for (final v in (j['b'] as Map<String, dynamic>)[b.name] as List) v as int],
        },
      );

  final String name;
  final int frequency;
  final Map<FanButton, List<int>> patterns;

  bool has(FanButton b) => patterns.containsKey(b);

  IrCode? codeFor(FanButton b) {
    final p = patterns[b];
    return p == null ? null : IrCode(frequency, p);
  }
}