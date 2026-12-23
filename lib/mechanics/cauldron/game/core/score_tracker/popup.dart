import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/text.dart';

class ScorePopup extends PositionComponent {
  static const double lifetime = 0.7;

  final String text;
  final Color color;

  double _elapsed = 0;

  ScorePopup({
    required Vector2 position,
    required this.text,
    required this.color,
  }) {
    this.position = position;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y -= 1.4 * dt;
    if (_elapsed >= lifetime) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final fade = 1 - (_elapsed / lifetime);
    if (fade <= 0) return;

    final paint = TextPaint(
      style: TextStyle(
        fontSize: 0.5,
        fontWeight: FontWeight.w900,
        color: color.withValues(alpha: fade),
      ),
    );

    paint.render(canvas, text, Vector2.zero(), anchor: Anchor.center);
  }
}
