import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/services/auth.dart';
import 'package:mocktail/mocktail.dart';


/// mocks req context
class MockRequestContext extends Mock implements RequestContext {}

/// same
class MockRequest extends Mock implements Request {}

/// same
class MockAuthService extends Mock implements AuthService {}
