import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/services/auth.dart';
import 'package:grimoji_shared/dto/auth.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final body = await context.request.json() as Map<String, dynamic>;
  final req = RefreshReq.fromJson(body);

  final tokens = await context.read<AuthService>().refresh(req.refreshToken);

  if (tokens == null) {
    return Response.json(
      statusCode: HttpStatus.unauthorized,
      body: {'error': 'invalid or expired refresh token'},
    );
  }

  return Response.json(body: tokens.toJson());
}
