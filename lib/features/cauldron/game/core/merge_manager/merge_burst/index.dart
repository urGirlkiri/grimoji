import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:grimoji/features/cauldron/game/core/merge_manager/merge_burst/particle.dart';

class MergeBurst extends PositionComponent {
  static const double lifetime = 0.45;
  static const int particleCount = 12;

  final Color color;
  final Random _random = Random();
  final List<BurstParticle> _particles = [];

  double _elapsed = 0;

  MergeBurst({required Vector2 position, required this.color}) {
    this.position = position;
    for (var i = 0; i < particleCount; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final speed = 3 + _random.nextDouble() * 6;
      final upwardBias = _random.nextDouble();

      _particles.add(
        BurstParticle(
          offset: Vector2.zero(),
          velocity: Vector2(
            cos(angle) * speed,
            sin(angle) * speed - upwardBias,
          ),
          radius: 0.05 + _random.nextDouble() * 0.08,
          fadeDelay: _random.nextDouble() * 0.2,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;

    for (final p in _particles) {
      p.offset.add(p.velocity * dt);
    }

    if (_elapsed >= lifetime) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = _elapsed / lifetime;
    for (final p in _particles) {
      final localT = ((t - p.fadeDelay) / (1 - p.fadeDelay))
          .clamp(0.0, 1.0)
          .toDouble();
      final alpha = (1 - localT) * 0.9;

      if (alpha <= 0) continue;

      canvas.drawCircle(
        Offset(p.offset.x, p.offset.y),
        p.radius * (1 - localT * 0.6),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
    super.render(canvas);
  }
}
