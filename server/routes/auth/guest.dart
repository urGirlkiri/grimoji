import 'dart:developer';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/services/auth.dart';
import 'package:grimoji_shared/dto/auth.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final body = await context.request.json() as Map<String, dynamic>;
  final req = GuestAuthReq.fromJson(body);

  log(req.toString());

  if (req.deviceId.length < 8) {
    return Response.json(
      statusCode: HttpStatus.badRequest,
      body: {'error': 'deviceId is too short'},
    );
  }

  final tokens = await context.read<AuthService>().guestLogin(req.deviceId);

  if (tokens == null) {
    return Response.json(
      statusCode: HttpStatus.conflict,
      body: {'error': 'player already exists for this device'},
    );
  }

  return Response.json(body: tokens.toJson());
}
