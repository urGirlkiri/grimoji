import 'dart:convert';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/mock.dart';
import 'package:grimoji_server/services/auth.dart';
import 'package:grimoji_shared/dto/auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../routes/auth/guest.dart' as route;

void main() {
  group('/auth/guest', () {
    late RequestContext context;
    late Request request;
    late AuthService auth;

    const deviceId = '12345678';

    setUp(() {
      context = MockRequestContext();
      request = MockRequest();
      auth = MockAuthService();

      when(() => context.request).thenReturn(request);
      when(() => context.read<AuthService>()).thenReturn(auth);
      when(() => request.method).thenReturn(HttpMethod.post);
    });

    test('POST returns guest credentials as JSON', () async {
      const tokens = AuthTokenResp(
        playerId: 'test-id',
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        expiresIn: 3600,
      );

      when(
        () => request.json(),
      ).thenAnswer((_) async => {'deviceId': deviceId});

      when(
        () => auth.guestLogin(deviceId),
      ).thenAnswer((_) async => tokens);

      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.ok);
      expect(jsonDecode(await response.body()), equals(tokens.toJson()));
      verify(() => auth.guestLogin(deviceId)).called(1);
    });

    test('POST rejects short device IDs with a JSOn error', () async {
      when(() => request.json()).thenAnswer((_) async => {'deviceId': 'short'});

      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.badRequest);
      expect(
        jsonDecode(await response.body()),
        equals({'error': 'deviceId is too short'}),
      );

      verifyNever(() => auth.guestLogin(any()));
    });

    test('GET returns 405 without creating a guest', () async {
      when(() => request.method).thenReturn(HttpMethod.get);

      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.methodNotAllowed);

      verifyNever(() => request.json());
      verifyNever(() => auth.guestLogin(any()));
    });

    test('POST should return 409 when player already exists', () async {
      when(() => request.json()).thenAnswer(
        (_) async => {'deviceId': deviceId},
      );

      when(() => auth.guestLogin(deviceId)).thenAnswer((_) async => null);

      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.conflict);
      expect(
        jsonDecode(await response.body()),
        equals({'error': 'player already exists for this device'}),
      );
    });
  });
}
