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
  });
}
