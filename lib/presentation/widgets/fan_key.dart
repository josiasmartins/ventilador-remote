import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/fan_button.dart';

/// Botão redondo do ventilador, com ponto verde quando tem código.
class FanKey extends StatelessWidget {
  const FanKey({
    super.key,
    required this.button,
    required this.configured,
    required this.onTap,
    required this.onLongPress,
    this.big = false,
    this.label,
  });

  final FanButton button;
  final bool configured;
  final bool big;
  final String? label;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final size = big ? 150.0 : 76.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: big ? AppColors.primary : AppColors.surfaceHigh,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                onLongPress: onLongPress,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Icon(button.icon,
                      size: big ? 64 : 30,
                      color: big ? AppColors.background : null),
                ),
              ),
            ),
            Positioned(
              right: big ? 14 : 4,
              top: big ? 14 : 4,
              child: Icon(Icons.circle,
                  size: 12,
                  color: configured ? Colors.greenAccent : Colors.white24),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(label ?? button.label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}