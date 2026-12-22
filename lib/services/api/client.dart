import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:grimoji_shared/dto/health.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';

class ApiClient {
  static const timeoutDuration = Duration(seconds: 5);
  static final _log = Logger('ApiClient');

  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? dotenv.env['API_URL']!;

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
