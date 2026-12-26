import 'package:grimoji/services/api_client/auth.dart';
import 'package:grimoji/services/api_client/index.dart';
import 'package:grimoji_shared/dto/auth.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class MockAuthApi extends AuthApi {
  MockAuthApi()
    : super(
        ApiClient(client: MockClient((_) async => http.Response('{}', 500))),
      );

  var guestCalls = 0;
  var refreshCalls = 0;

  final guestResults = <AuthTokenResp?>[];
  final refreshResults = <AuthTokenResp?>[];

  @override
  Future<AuthTokenResp?> guest(String deviceId) async {
    guestCalls++;
    return guestResults.removeAt(0);
  }

  @override
  Future<AuthTokenResp?> refresh(String token) async {
    refreshCalls++;
    return refreshResults.removeAt(0);
  }
}
