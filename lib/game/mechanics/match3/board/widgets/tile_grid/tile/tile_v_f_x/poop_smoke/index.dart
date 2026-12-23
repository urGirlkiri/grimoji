import 'dart:async';
import 'dart:math';

import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/tile/tile_v_f_x/poop_smoke/painter.dart';
import 'package:grimoji/game/mechanics/match3/models/particle.dart';
import 'package:material_ui/material_ui.dart';

class PoopSmoke extends StatefulWidget {
  final double size;
  const PoopSmoke({super.key, required this.size});

  @override
  State<PoopSmoke> createState() => _PoopSmokeState();
}

class _PoopSmokeState extends State<PoopSmoke> {
  static const _tick = Duration(milliseconds: 50);
  static const _greenShades = [
    Color(0xFF66BB6A),
    Color(0xFF43A047),
    Color(0xFF2E7D32),
  ];

  final List<GridParticle> _particles = [];
  final Random _random = Random();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _spawnBurst();
    _timer = Timer.periodic(_tick, _onTick);
  }

  void _onTick(Timer timer) {
    const dt = 0.05;

    for (final p in _particles) {
      p.update(dt, gravity: -25.0, drag: 0.96);
      p.size += 18.0 * dt;
    }
    _particles.removeWhere((p) => p.life <= 0);

    if (_particles.isEmpty) {
      timer.cancel();
      _timer = null;
    }

    if (mounted) setState(() {});
  }

  void _spawnBurst() {
    final w = widget.size;
    final centerX = w / 2;
    final centerY = w / 2;

    for (int i = 0; i < 24; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final speed = 15.0 + _random.nextDouble() * 35.0;

      _particles.add(
        GridParticle(
          x: centerX + (cos(angle) * w * 0.15),
          y: centerY + w * 0.15 + (sin(angle) * w * 0.1),
          vx: cos(angle) * speed,
          vy: sin(angle) * speed * 0.5 - (10.0 + _random.nextDouble() * 30.0),
          size: 3.0 + _random.nextDouble() * 5.0,
          color: _greenShades[_random.nextInt(_greenShades.length)],
          maxLife: 0.7 + _random.nextDouble() * 0.6,
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_particles.isEmpty) return const SizedBox.shrink();

    return OverflowBox(
      maxWidth: widget.size,
      maxHeight: widget.size,
      alignment: Alignment.center,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(widget.size, widget.size),
          painter: SmokePainter(_particles),
        ),
      ),
    );
  }
}
