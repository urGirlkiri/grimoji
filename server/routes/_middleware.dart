import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/db/pool.dart';
import 'package:grimoji_server/services/auth.dart';

final _pool = dbPool();
final _authService = AuthService(_pool);

Handler middleware(Handler handler) {
  return handler
      .use(requestLogger())
      .use(provider<AuthService>((_) => _authService));
}
