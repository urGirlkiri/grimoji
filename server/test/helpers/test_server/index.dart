import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:grimoji_server/services/auth.dart';
import 'package:postgres/postgres.dart';

typedef JsonResponse = ({int status, Map<String, dynamic> body});
const localHost = 'http://127.0.0.1';

class TestServer {
  TestServer(this.db)
    : auth = AuthService(db),
      deviceId =
          'integration-${DateTime.now().microsecondsSinceEpoch}-'
          '${Random().nextInt(1 << 32)}';

  final Pool<void> db;
  final AuthService auth;
  final String deviceId;

  late final Uri baseUrl;
  late final HttpClient client;

  Future<JsonResponse> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final request = await client.postUrl(baseUrl.resolve(path));
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(body));

    final response = await request.close();
    final text = await utf8.decoder.bind(response).join();

    return (
      status: response.statusCode,
      body: jsonDecode(text) as Map<String, dynamic>,
    );
  }
}
