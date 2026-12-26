import 'package:flutter_test/flutter_test.dart';
import 'package:grimoji/services/api_client/index.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('postJson should return decoded body with ok status', () async {
    final client = ApiClient(
      baseUrl: 'http://x',
      client: MockClient((req) async {
        expect(req.headers['content-type'], contains('application/json'));
        return http.Response('{"ok":true}', 200);
      }),
    );

    expect(client.postJson('/x', {'a': 1}), {'ok': true});
  });

   test('postJson should return null on 500 and on throw', () async {
    final failing = ApiClient(
      baseUrl: 'http://x',
      client: MockClient((_) async => http.Response('nope', 500)),
    );
    expect(await failing.postJson('/x', {}), isNull);

    final throwing = ApiClient(
      baseUrl: 'http://x',
      client: MockClient((_) async => throw Exception('dead')),
    );
    expect(await throwing.postJson('/x', {}), isNull);
  });
}
