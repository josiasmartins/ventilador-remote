import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'presentation/fan_page.dart';

class FanApp extends StatelessWidget {
  const FanApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Ventilador',
        theme: AppTheme.dark,
        home: const FanPage(),
      );
}