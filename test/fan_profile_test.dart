import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ventilador_remote/domain/fan_button.dart';
import 'package:ventilador_remote/domain/fan_profile.dart';

void main() {
  test('banco embutido: todos os perfis têm Ligar válido', () {
    final list = jsonDecode(File('assets/fan_profiles.json').readAsStringSync()) as List;
    final profiles = [for (final j in list) FanProfile.fromJson(j as Map<String, dynamic>)];
    expect(profiles.length, greaterThan(100));
    for (final p in profiles) {
      final power = p.codeFor(FanButton.power);
      expect(power, isNotNull, reason: p.name);
      expect(power!.pattern.length, greaterThan(3), reason: p.name);
      expect(power.frequency, inInclusiveRange(30000, 60000), reason: p.name);
    }
  });
}