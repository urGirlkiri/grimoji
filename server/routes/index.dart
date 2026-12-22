import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_shared/dto/health.dart';

Response onRequest(RequestContext context) {
  return Response.json(
    body: const HealthDto(
      ok: true,
      service: 'grimoji',
      version: '0.0.2',
    ).toJson(),
  );
}
