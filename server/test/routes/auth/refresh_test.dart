import 'dart:convert';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/mock.dart';
import 'package:grimoji_server/services/auth.dart';
import 'package:grimoji_shared/dto/auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../routes/auth/refresh.dart' as route;

void main() {
  group('/auth/refresh', () {
    late RequestContext context;
    late Request request;
    late AuthService auth;

    setUp(() {
      context = MockRequestContext();
      request = MockRequest();
      auth = MockAuthService();

      when(() => context.request).thenReturn(request);
      when(() => context.read<AuthService>()).thenReturn(auth);
      when(() => request.method).thenReturn(HttpMethod.post);
    });

    test('POST returns replacement credentials', () async {
      const tokens = AuthTokenResp(
        playerId: 'test-id',
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
        expiresIn: 3600,
      );

      when(
        () => request.json(),
      ).thenAnswer((_) async => {'refreshToken': 'old-refresh'});

      when(
        () => auth.refresh('old-refresh'),
      ).thenAnswer((_) async => tokens);

      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.ok);
      expect(jsonDecode(await response.body()), equals(tokens.toJson()));
      verify(() => auth.refresh('old-refresh')).called(1);
    });

    test('POST returns JSON 401 for rejected creds', () async {
      when(
        () => request.json(),
      ).thenAnswer((_) async => {'refreshToken': 'invalid-refresh'});
      when(
        () => auth.refresh('invalid-refresh'),
      ).thenAnswer((_) async => null);


      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.unauthorized);
      expect(
        jsonDecode(await response.body()),
        equals({'error': 'invalid or expired refresh token'}),
      );

      verifyNever(() => auth.guestLogin(any()));
    });

    test('GET returns 405 without  refreshing', () async {
      when(() => request.method).thenReturn(HttpMethod.get);

      final response = await route.onRequest(context);

      expect(response.statusCode, HttpStatus.methodNotAllowed);

      verifyNever(() => request.json());
      verifyNever(() => auth.refresh(any()));
    });
  });
}
