import 'package:grimoji_server/config.dart';
import 'package:postgres/postgres.dart';

Pool<void> openTestDb() {
  final value = requireConfig('TEST_DATABASE_URL');

  final url = Uri.parse(value);
  final credentials = url.userInfo.split(':');

  if (!['postgres', 'postresql'].contains(url.scheme) ||
      !['localhost', '127.0.0.1', '::1'].contains(url.host) ||
      url.pathSegments.length != 1 ||
      !url.pathSegments.single.endsWith('_test') ||
      credentials.length != 2) {
    throw StateError(
      'Use PostgreSQL URL with a database ending with _test',
    );
  }

  return Pool.withEndpoints([
    Endpoint(
      host: url.host,
      port: url.hasPort ? url.port : 5432,
      database: url.pathSegments.single,
      username: Uri.decodeComponent(credentials.first),
      password: Uri.decodeComponent(credentials.last),
    ),
  ], settings: const PoolSettings(sslMode: SslMode.disable));
}
