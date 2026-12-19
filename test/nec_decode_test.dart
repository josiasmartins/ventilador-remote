import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ventilador_remote/domain/fan_button.dart';
import 'package:ventilador_remote/domain/fan_profile.dart';
import 'package:ventilador_remote/presentation/fan_controller.dart';

void main() {
  test('decodifica NEC do Generic_Floor_Fan (endereço 1, comandos 3/7/B/F)', () {
    final list = jsonDecode(File('assets/fan_profiles.json').readAsStringSync()) as List;
    final p = [for (final j in list) FanProfile.fromJson(j as Map<String, dynamic>)]
        .firstWhere((p) => p.name == 'Generic_Floor_Fan');
    expect(FanController.decodeNec(p.codeFor(FanButton.power)!), (1, 3));
    expect(FanController.decodeNec(p.codeFor(FanButton.speedUp)!), (1, 7));
    expect(FanController.decodeNec(p.codeFor(FanButton.timer)!), (1, 11));
    expect(FanController.decodeNec(p.codeFor(FanButton.mode)!), (1, 15));
  });
}