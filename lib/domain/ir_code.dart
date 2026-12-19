/// Um sinal infravermelho pronto para emitir.
class IrCode {
  const IrCode(this.frequency, this.pattern);

  final int frequency;

  /// Tempos em microssegundos: marca, espaço, marca, espaço...
  final List<int> pattern;

  /// Aceita três formatos:
  /// - NEC: 8 dígitos hex, ex. `00FF18E7` (endereço, ~endereço, comando, ~comando)
  /// - Pronto: `0000 006D 0022 0000 ...`
  /// - Bruto: `38000: 9000 4500 560 560 ...` (a frequência é opcional)
  static IrCode? parse(String input) {
    final text = input.trim();
    if (text.isEmpty) return null;
    final nec = RegExp(r'^(0x)?([0-9a-fA-F]{8}|[0-9a-fA-F]{12})$').firstMatch(text);
    if (nec != null) return fromNec(nec.group(2)!);
    final tokens = text.split(RegExp(r'[\s,]+')).where((t) => t.isNotEmpty).toList();
    if (tokens.length > 4 &&
        tokens.every((t) => RegExp(r'^[0-9a-fA-F]{4}$').hasMatch(t)) &&
        tokens.first == '0000') {
      return _pronto(tokens);
    }
    return _raw(text);
  }

  static IrCode fromNec(String hex) {
    final bytes = [
      for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)
    ];
    return IrCode(38000, necPattern(bytes));
  }

  /// Quadro NEC: cabeçalho 9000/4500, bits LSB primeiro, marca final.
  static List<int> necPattern(List<int> bytes) {
    final p = <int>[9000, 4500];
    for (final b in bytes) {
      for (var bit = 0; bit < 8; bit++) {
        p
          ..add(560)
          ..add((b >> bit) & 1 == 1 ? 1690 : 560);
      }
    }
    return p..add(560);
  }

  static IrCode? _pronto(List<String> t) {
    final v = [for (final s in t) int.parse(s, radix: 16)];
    if (v[1] == 0) return null;
    final freq = (1000000 / (v[1] * 0.241246)).round();
    final once = v[2];
    final repeat = v[3];
    final count = once > 0 ? once : repeat;
    final start = 4 + (once > 0 ? 0 : once * 2);
    if (count == 0 || v.length < start + count * 2) return null;
    final period = 1000000 / freq;
    return IrCode(freq, [
      for (var i = 0; i < count * 2; i++) (v[start + i] * period).round(),
    ]);
  }

  static IrCode? _raw(String text) {
    var freq = 38000;
    var body = text;
    final colon = text.indexOf(':');
    if (colon > 0) {
      freq = int.tryParse(text.substring(0, colon).trim()) ?? 38000;
      body = text.substring(colon + 1);
    }
    final nums = body.split(RegExp(r'[\s,]+')).where((s) => s.isNotEmpty).map(int.tryParse).toList();
    if (nums.length < 2 || nums.contains(null) || nums.any((n) => n! <= 0)) return null;
    return IrCode(freq, nums.cast<int>());
  }
}