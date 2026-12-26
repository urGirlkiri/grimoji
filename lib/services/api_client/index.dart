import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:grimoji_shared/dto/health.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';

class ApiClient {
  static const timeoutDuration = Duration(seconds: 5);
  static const defaultBaseUrl = 'https://api.grimoji.io';
  static final _log = Logger('ApiClient');

  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? _resolveBaseUrl();

  static String _resolveBaseUrl() {
    final configured = dotenv.isInitialized ? dotenv.env['API_URL'] : null;

    if (configured != null && configured.isNotEmpty) return configured;

    assert(() {
      _log.warning(
        'API_URL missing from the bundled .env, using $defaultBaseUrl',
      );
      return true;
    }());

    return defaultBaseUrl;
  }

  Future<Map<String, dynamic>?> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(timeoutDuration);
      if (res.statusCode != 200) {
        _log.warning('POST $path said ${res.statusCode}');
        return null;
      }
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      _log.fine('POST $path failed: $e');
      return null;
    }
  }

  Future<HealthDto?> health() async {
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/'))
          .timeout(timeoutDuration);

      if (res.statusCode != 200) {
        _log.warning('health check said ${res.statusCode} ');
        return null;
      }
      return HealthDto.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      _log.fine('server unreachable: $e');
      return null;
    }
  }
}
