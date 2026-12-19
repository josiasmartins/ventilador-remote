import 'package:flutter_test/flutter_test.dart';
import 'package:ventilador_remote/domain/ir_code.dart';

void main() {
  test('NEC: 4 bytes viram 67 pulsos', () {
    final c = IrCode.parse('00FF18E7')!;
    expect(c.frequency, 38000);
    expect(c.pattern.length, 2 + 64 + 1);
    expect(c.pattern.take(2), [9000, 4500]);
  });

  test('Pronto: converte para microssegundos', () {
    final c = IrCode.parse('0000 006D 0001 0000 0010 0010')!;
    expect(c.frequency, closeTo(38000, 300));
    expect(c.pattern.length, 2);
    expect(c.pattern.first, closeTo(421, 5));
  });

  test('Bruto com frequência', () {
    final c = IrCode.parse('36000: 9000 4500 560')!;
    expect(c.frequency, 36000);
    expect(c.pattern, [9000, 4500, 560]);
  });

  test('texto inválido', () {
    expect(IrCode.parse('abc'), isNull);
    expect(IrCode.parse(''), isNull);
  });
}