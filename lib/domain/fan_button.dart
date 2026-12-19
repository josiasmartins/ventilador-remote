import 'package:flutter/material.dart';

/// Botões do ventilador. Cada um guarda o código IR do controle original.
enum FanButton {
  power('Ligar/Desligar', Icons.power_settings_new),
  speedUp('Mais forte', Icons.add),
  speedDown('Mais fraco', Icons.remove),
  oscillate('Oscilar', Icons.swap_horiz),
  mode('Modo', Icons.air),
  timer('Timer', Icons.timer_outlined);

  const FanButton(this.label, this.icon);
  final String label;
  final IconData icon;
}