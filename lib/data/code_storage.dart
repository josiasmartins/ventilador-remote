import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/fan_button.dart';

/// Guarda o código de cada botão, como texto, no celular.
class CodeStorage {
  static const _key = 'fan_codes';

  Future<Map<FanButton, String>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final b in FanButton.values)
        if (map[b.name] is String) b: map[b.name] as String,
    };
  }

  Future<String?> loadProfile() async =>
      (await SharedPreferences.getInstance()).getString('fan_profile');

  Future<void> saveProfile(String name) async =>
      (await SharedPreferences.getInstance()).setString('fan_profile', name);

  Future<void> save(Map<FanButton, String> codes) async =>
      (await SharedPreferences.getInstance()).setString(
          _key, jsonEncode({for (final e in codes.entries) e.key.name: e.value}));
}