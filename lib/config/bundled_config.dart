import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/store_config.dart';

/// Bundled config asset, same shape as the server `GET /config` response
/// (`{ "data": { "appearance": { ... } } }`).
///
/// In demo mode (`DEMO_MODE=true`) styles are initialized from this file;
/// the live style switchers then act as runtime overrides on top of it.
/// Production builds ignore it and use the server config instead.
const String kBundledConfigAsset = 'assets/config.json';

/// Loads and parses [kBundledConfigAsset] via [AppConfig.fromJson].
/// Falls back to defaults if the asset is missing or malformed.
Future<AppConfig> loadBundledConfig() async {
  try {
    final raw = await rootBundle.loadString(kBundledConfigAsset);
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return AppConfig.fromJson(decoded);
    }
    if (decoded is Map) {
      return AppConfig.fromJson(Map<String, dynamic>.from(decoded));
    }
  } catch (_) {
    // Fall through to defaults.
  }
  return const AppConfig();
}
