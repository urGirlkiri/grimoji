import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grimoji/services/api_client/auth.dart';
import 'package:grimoji/services/api_client/index.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('guest should map a 200 body into AuthTokenResp', () async {
    final api = AuthApi(
      ApiClient(
        baseUrl: 'http://x',
        client: MockClient(
          (req) async => http.Response(
            jsonEncode({
              'playerId': 'p1',
              'accessToken': 'a',
              'refreshToken': 'r',
              'expiresIn': 3600,
            }),
            200,
          ),
        ),
      ),
    );

    final tokens = await api.guest('device-1');

    expect(tokens?.playerId, 'p1');
    expect(tokens?.refreshToken, 'r');
  });

  test('guest should return null on 409', () async {
    final api = AuthApi(
      ApiClient(
        baseUrl: 'http://x',
        client: MockClient(
          (req) async => http.Response('{"error": "taken"}', 409),
        ),
      ),
    );
    expect(await api.guest('device-1'), isNull);
  });
}
