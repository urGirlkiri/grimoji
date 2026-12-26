import 'dart:convert';
import 'dart:math';

import 'package:grimoji/services/api_client/auth.dart';
import 'package:grimoji_shared/dto/auth.dart';
import 'package:hive/hive.dart';
import 'package:logging/logging.dart';

class GuestSession {
  GuestSession._(this._auth, this._box);

  static const _boxName = 'guest_session';
  static final _log = Logger('GuestSession');

  final AuthApi _auth;
  final Box _box;

  String? get playerId => _box.get('playerId') as String?;
  bool get isSignedIn => playerId != null;

  static Future<GuestSession> open(AuthApi auth) async {
    final box = await Hive.openBox(_boxName);
    return GuestSession._(auth, box);
  }

  String _deviceId() {
    var id = _box.get('deviceId') as String?;
    if (id == null) {
      final random = Random.secure();
      id = base64UrlEncode(List<int>.generate(18, (__) => random.nextInt(256)));
      _box.put('deviceId', id);
    }
    return id;
  }

  Future<bool> sync() async {
    AuthTokenResp? tokens;
    final stored = _box.get('refreshToken') as String?;
    _log.fine('sync: stored creds ${stored == null ? 'absent' : 'present'}');

    if (stored != null) {
      tokens = await _auth.refresh(stored);
      _log.fine('refresh ${tokens == null ? 'rejected' : 'rotated'}');
    }

    if (tokens == null) {
      tokens = await _auth.guest(_deviceId());
      _log.fine('guest ${tokens == null ? 'failed' : 'created new player'}');
    }

    if (tokens == null) {
      _box.delete('deviceId');
      tokens = await _auth.guest(_deviceId());
      _log.fine('deviceId rotated, retry ${tokens == null ? 'failed' : 'ok'}');
    }

    if (tokens == null) {
      _log.warning('sync failed, keeping cached session (offline?)');

      return isSignedIn;
    }

    await _box.putAll({
      'playerId': tokens.playerId,
      'accessToken': tokens.accessToken,
      'refreshToken': tokens.refreshToken,
      'accessExpiresAt': DateTime.now()
          .add(Duration(seconds: tokens.expiresIn))
          .millisecondsSinceEpoch,
    });

    _log.fine('session live for player ${tokens.playerId}');

    return true;
  }
}
