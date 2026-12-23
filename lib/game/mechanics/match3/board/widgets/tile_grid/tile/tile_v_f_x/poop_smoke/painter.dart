import 'package:grimoji/game/mechanics/match3/models/particle.dart';
import 'package:material_ui/material_ui.dart';

class SmokePainter extends CustomPainter {
  final List<GridParticle> particles;

  SmokePainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);

    for (final p in particles) {
      if (p.life <= 0) continue;
      paint.color = p.color.withValues(alpha: p.alpha * 0.55);
      canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SmokePainter oldDelegate) => true;
}
