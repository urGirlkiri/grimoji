import 'dart:io';

import 'package:dart_frog/dart_frog.dart' as frog;
import 'package:grimoji_server/services/auth.dart';
import 'package:postgres/postgres.dart' show Sql;
import 'package:test/test.dart';

import '../../../routes/auth/guest.dart' as guest;
import '../../../routes/auth/refresh.dart' as refresh;
import '../test_db.dart';
import 'index.dart';

Future<TestServer> startTestServer() async {

  final db = openTestDb();
  addTearDown(db.close);

  await db.execute('SELECT 1');

  final fixture = TestServer(db);
  addTearDown(() async {
    await db.execute(
      Sql.named('DELETE FROM players WHERE device_id =@id'),
      parameters: {'id': fixture.deviceId},
    );
  });

  Future<frog.Response> dispatch(frog.RequestContext context) async {
    return switch (context.request.uri.path) {
      '/auth/guest' => guest.onRequest(context),
      '/auth/refresh' => refresh.onRequest(context),
      _ => frog.Response(statusCode: HttpStatus.notFound),
    };
  }

  final handler = frog.provider<AuthService>((_) => fixture.auth)(dispatch);

  final server = await frog.serve(
    handler,
    InternetAddress.loopbackIPv4,
    0,
  );
  addTearDown(() => server.close(force: true));

  fixture.baseUrl = Uri.parse('$localHost:${server.port}');
  // ignore: cascade_invocations
  fixture.client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  addTearDown(() => fixture.client.close(force: true));

  return fixture;
}
