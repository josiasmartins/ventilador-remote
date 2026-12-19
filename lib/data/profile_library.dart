import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/fan_profile.dart';

/// Banco de códigos de controles de ventilador embutido no app.
class ProfileLibrary {
  List<FanProfile>? _cache;

  Future<List<FanProfile>> all() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/fan_profiles.json');
    final list = jsonDecode(raw) as List;
    return _cache = [
      for (final j in list) FanProfile.fromJson(j as Map<String, dynamic>),
    ];
  }

  Future<FanProfile?> byName(String? name) async {
    if (name == null) return null;
    for (final p in await all()) {
      if (p.name == name) return p;
    }
    return null;
  }
}