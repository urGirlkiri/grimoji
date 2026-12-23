import 'package:flame_forge2d/flame_forge2d.dart';

class BurstParticle {
  final Vector2 offset;
  final Vector2 velocity;
  final double radius;
  final double fadeDelay;

  BurstParticle({
    required this.offset,
    required this.velocity,
    required this.radius,
    required this.fadeDelay,
  });
}
