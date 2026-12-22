import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/version.dart';
import 'package:grimoji_shared/dto/health.dart';

Response onRequest(RequestContext context) {
  return Response.json(
    body: HealthDto(
      ok: true,
      service: 'grimoji',
      version: serverVersion(),
    ).toJson(),
  );
}
