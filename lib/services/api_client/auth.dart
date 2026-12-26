import 'package:grimoji/services/api_client/index.dart';
import 'package:grimoji_shared/dto/auth.dart';

class AuthApi {
  AuthApi(this._client);

  final ApiClient _client;

  Future<AuthTokenResp?> guest(String deviceId) async {
    final body = await _client.postJson(
      '/auth/guest',
      GuestAuthReq(deviceId: deviceId).toJson(),
    );

    return body == null ? null : AuthTokenResp.fromJson(body);
  }

  Future<AuthTokenResp?> refresh(String refreshToken) async {
    final body = await _client.postJson(
      '/auth/refresh',
      RefreshReq(refreshToken: refreshToken).toJson(),
    );

    return body == null ? null : AuthTokenResp.fromJson(body);
  }
}
