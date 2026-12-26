import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

import '../../helpers/test_server/index.dart';
import '../../helpers/test_server/start.dart';

void main() {
  group('Refresh HTTP intergration', () {
    late TestServer server;
    late Map<String, dynamic> original;

    setUp(() async {
      server = await startTestServer();

      final created = await server.post('/auth/guest', {
        'deviceId': server.deviceId,
      });

      original = created.body;
      expect(created.status, HttpStatus.ok);
    });

    Future<JsonResponse> refresh(String token) =>
        server.post('/auth/refresh', {'refreshToken': token});

    test('refresh should rotate creds and keep the same player', () async {
      final rotated = await refresh(original['refreshToken'] as String);

      expect(rotated.status, HttpStatus.ok);
      expect(rotated.body['playerId'], original['playerId']);
      expect(rotated.body['refreshToken'], isNot(original['refreshToken']));
      expect(
        server.auth.verifyAccess(rotated.body['accessToken'] as String),
        original['playerId'],
      );
    });

    test('reusing an old refresh token should return a 401', () async {
      final first = await refresh(original['refreshToken'] as String);
      expect(first.status, HttpStatus.ok);

      final reused = await refresh(original['refreshToken'] as String);
      expect(reused.status, HttpStatus.unauthorized);

      expect(reused.body, {'error': 'invalid or expired refresh token'});
    });

    for (final state in ['expired', 'revoked']) {
      test('$state refresh cred should be rejected', () async {
        final assignment = state == 'expired'
            ? "expires_at = now() - interval '1 second'"
            : 'revoked_at = now()';

        await server.db.execute(
          Sql.named(
            'UPDATE sessions SET $assignment WHERE player_id=@id',
          ),
          parameters: {'id': original['playerId']},
        );

        final response = await refresh(original['refreshToken'] as String);

        expect(response.status, HttpStatus.unauthorized);
        expect(response.body, {'error': 'invalid or expired refresh token'});
      });
    }

    test('unknown refresh cred should return 401', () async {
      final response = await refresh('not-a-real-tok');

      expect(response.status, HttpStatus.unauthorized);
      expect(response.body, {'error': 'invalid or expired refresh token'});
    });

    test('concurrent refreshes should only produce one winner', () async {
      final responses = await Future.wait([
        refresh(original['refreshToken'] as String),
        refresh(original['refreshToken'] as String),
      ]);

      expect(
        responses.map((r) => r.status),
        unorderedEquals([HttpStatus.ok, HttpStatus.unauthorized]),
      );
    });
  });
}
