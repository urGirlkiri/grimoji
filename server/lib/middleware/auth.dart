import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/services/auth.dart';

/// intercepts all requests and check if they're authorized
Middleware authMiddleware() {
  return (handler) {
    return (context) async {
      final header = context.request.headers[HttpHeaders.authorizationHeader];

      if (header == null || !header.startsWith('Bearer ')) {
        return Response(statusCode: HttpStatus.unauthorized);
      }

      final playerId = context.read<AuthService>().verifyAccess(
        header.substring(7),
      );

      if (playerId == null) {
        return Response(statusCode: HttpStatus.unauthorized);
      }

      return handler(context.provide<String>(() => playerId));
    };
  };
}
