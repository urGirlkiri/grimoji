import 'dart:io';

String? _cached;

/// returnes [_cached] pubspec version
String serverVersion() {
  if (_cached != null) return _cached!;
  try {
    final content = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(content);
    _cached = match?.group(1) ?? 'unknown';
  } on Exception {
    _cached = 'unknown';
  }
  return _cached!;
}
