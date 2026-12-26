import 'dart:io';

import 'package:test/test.dart';

import '../../helpers/test_server/index.dart';
import '../../helpers/test_server/start.dart';

void main() {
  group('Guest HTTP integration', () {
    late TestServer server;

    setUp(() async {
      server = await startTestServer();
    });

    test('route should create n persists a player with usable cred', () async {
      final response = await server.post('/auth/guest', {
        'deviceId': server.deviceId,
      });

      expect(response.status, HttpStatus.ok);

      final body = response.body;
      final playerId = body['playerId'] as String;

      expect(playerId, isNotEmpty);
    });

    test('re-reg an existing device should be rejected', () async {
      final first = await server.post('/auth/guest', {
        'deviceId': server.deviceId,
      });
      expect(first.status, HttpStatus.ok);

      final again = await server.post('/auth/guest', {
        'deviceId': server.deviceId,
      });

      expect(again.status, HttpStatus.conflict);
      expect(again.body, {
        'error': 'player already exists for this device',
      });

      final revived = await server.post('/auth/refresh', {
        'refreshToken': first.body['refreshToken'],
      });

      expect(revived.status, HttpStatus.ok);
      expect(revived.body['playerId'], first.body['playerId']);
    });
  });
}
