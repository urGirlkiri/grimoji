import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:grimoji_shared/dto/auth.dart';
import 'package:postgres/postgres.dart';

const _accessTtl = Duration(hours: 1);
const _refreshTtl = Duration(days: 30);

/// Issues and validates auth tokens for players.
class AuthService {
  /// Creates an [AuthService] backed by the given database pool.
  AuthService(this.db);

  /// The database connection pool.
  final Pool<void> db;

  String get _secret {
    final secret = Platform.environment['JWT_SECRET'];
    if (secret == null || secret.isEmpty) {
      throw StateError('JWT_SECRET environment variable is not set');
    }
    return secret;
  }

  /// Upserts a player for [deviceId] and returns a fresh token pair.
  Future<AuthTokenResp> guestLogin(String deviceId) async {
    final rows = await db.execute(
      Sql.named(
        'INSERT INTO players (device_id) VALUES (@deviceId) '
        'ON CONFLICT (device_id) DO UPDATE SET device_id = EXCLUDED.device_id '
        'RETURNING id',
      ),
      parameters: {'deviceId': deviceId},
    );
    final playerId = rows.first[0].toString();

    return _issuePair(playerId);
  }

  /// refreshes a player's session [refreshToken]
  Future<AuthTokenResp?> refresh(String refreshToken) async {
    final hash = _hash(refreshToken);
    final rows = await db.execute(
      Sql.named(
        'SELECT id, player_id FROM sessions '
        'WHERE refresh_hash = @h AND revoked_at IS NULL AND expires_at > now()',
      ),
      parameters: {'h': hash},
    );

    if (rows.isEmpty) return null;

    await db.execute(
      Sql.named('UPDATE sessions SET revoked_at = now() WHERE id = @id'),
      parameters: {'id', rows.first[0]},
    );

    return _issuePair(rows.first[1].toString());
  }

  /// verifies that a [token] is actually valid
  String? verifyAccess(String token) {
    try {
      return JWT.verify(token, SecretKey(_secret)).subject;
    } on JWTException {
      return null;
    }
  }

  Future<AuthTokenResp> _issuePair(String playerId) async {
    final accessToken = JWT(const {
      'iss': 'grimoji',
    }).sign(SecretKey(_secret), expiresIn: _accessTtl);

    final random = Random.secure();
    final refreshToken = base64UrlEncode(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    final refreshHash = _hash(refreshToken);
    final expiresAt = DateTime.now().add(_refreshTtl);

    await db.execute(
      Sql.named(
        'INSERT INTO sessions (player_id, refresh_hash, expires_at) '
        'VALUES (@playerId, @refreshHash, @expiresAt)',
      ),
      parameters: {
        'playerId': playerId,
        'refreshHash': refreshHash,
        'expiresAt': expiresAt,
      },
    );

    return AuthTokenResp(
      playerId: playerId,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: _accessTtl.inSeconds,
    );
  }

  String _hash(String token) => sha256.convert(utf8.encode(token)).toString();
}
