import 'dart:io';

import 'package:dotenv/dotenv.dart';

DotEnv? _dotEnv;

/// loads the .env 
void loadConfig() {
  _dotEnv ??= DotEnv()..load();
}

/// reads a config value give preference to environment
String? configValue(String key) {
  loadConfig();
  return Platform.environment[key] ?? _dotEnv![key];
}

/// Like [configValue] bt throws when key is missing / empty
String requireConfig(String key) {
  final value = configValue(key);
  if (value == null || value.isEmpty) {
    throw StateError(
      '$key is not set, either add it to the environment or .env',
    );
  }
  return value;
}
