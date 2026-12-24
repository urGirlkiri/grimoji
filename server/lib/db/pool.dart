import 'package:grimoji_server/config.dart';
import 'package:postgres/postgres.dart';

Pool<void>? _pool;

/// Returns the shared database connection pool, creating it on first use.
///
/// The pool is configured from the `DATABASE_URL` environment variable.
/// When unset, it falls back to the local development database. The
/// expected format is the standard postgres connection string:
///
/// ```text
/// postgres://user:password@host:port/database
/// ```
///
/// If the URL has no path segment, the database defaults to `grimoji`.
///
/// The pool is lazily created once and then reused for the lifetime of
/// the process so callers should not close it. Connections are opened
/// on demand as queries arrive, so the first query may be slower while
/// the initial connections are established.
Pool<void> dbPool() {
  final url = Uri.parse(requireConfig('DATABASE_URL'));

  final creds = url.userInfo.split(':');
  return _pool ??= Pool.withEndpoints(
    [
      Endpoint(
        host: url.host,
        port: url.port,
        database: url.pathSegments.isEmpty ? 'grimoji' : url.pathSegments.first,
        username: Uri.decodeComponent(creds.first),
        password: creds.length > 1 ? Uri.decodeComponent(creds.last) : '',
      ),
    ],
    settings: const PoolSettings(
      sslMode: SslMode.disable,
    ),
  );
}
