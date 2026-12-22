import 'dart:convert';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/version.dart';
import 'package:grimoji_shared/dto/health.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../routes/index.dart' as route;

class _MockRequestContext extends Mock implements RequestContext {}

void main() {
  group('GET /', () {
    test('responds 200 with service health info', () async {
      final context = _MockRequestContext();
      final response = route.onRequest(context);

      expect(response.statusCode, equals(HttpStatus.ok));

      final body = HealthDto.fromJson(
        jsonDecode(await response.body()) as Map<String, dynamic>,
      );

      expect(body.ok, isTrue);
      expect(body.service, equals('grimoji'));
      expect(body.version, equals(serverVersion()));
    });
  });
}
