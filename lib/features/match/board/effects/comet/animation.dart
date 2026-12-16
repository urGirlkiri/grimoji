import 'dart:math';

import 'package:grimoji/app/theme/palette.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/features/level/state.dart';
import 'package:grimoji/features/match/board/widgets/tile_grid/tile/tile_v_f_x/painter.dart';
import 'package:grimoji/features/match/constants.dart';
import 'package:grimoji/features/match/models/coordinate.dart';
import 'package:grimoji/features/match/models/particle.dart';
import 'package:grimoji/widgets/custom/emoji_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CometAnimation extends StatefulWidget {
  final TileCoordinate coord;
  final Offset start;
  final Offset target;
  final double tileWidth;

  const CometAnimation({
    super.key,
    required this.coord,
    required this.start,
    required this.target,
    required this.tileWidth,
  });

  @override
  State<CometAnimation> createState() => _CometAnimationState();
}

class _CometAnimationState extends State<CometAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _impactCalled = false;
  double _lastT = 0.0;

  final List<GridParticle> _particles = [];
  final Random _random = Random();

  double get _impactT =>
      cometFlyDuration.inMilliseconds / cometTotalDuration.inMilliseconds;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: cometTotalDuration,
    );

    _controller.addListener(_onTick);
    _controller.addStatusListener(_onStatus);
    _controller.forward();
  }

  void _onTick() {
    final t = _controller.value;

    if (!_impactCalled && t >= _impactT) {
      _impactCalled = true;
      _lastT = t;
      _spawnParticles();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<LevelState>().impactComet(widget.coord);
        }
      });
    }

    if (_particles.isNotEmpty) {
      final dt = t - _lastT;
      _lastT = t;
      for (final p in _particles) {
        p.update(dt, gravity: 300.0, drag: 0.92);
      }
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      if (mounted) context.read<LevelState>().completePowerupAnimation();
    }
  }

  void _spawnParticles() {
    for (int i = 0; i < 35; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final velocity = 140.0 + _random.nextDouble() * 260.0;

      _particles.add(
        GridParticle(
          x: widget.target.dx,
          y: widget.target.dy,
          vx: cos(angle) * velocity,
          vy: sin(angle) * velocity - 80.0,
          size: 3.0 + _random.nextDouble() * 5.0,
          color: _random.nextBool() ? palette.crimson : palette.dusk,
          maxLife: 0.4 + _random.nextDouble() * 0.4,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final impactT = _impactT;

        final dx = widget.target.dx - widget.start.dx;
        final dy = widget.target.dy - widget.start.dy;

        final travelAngle = atan2(dy, dx);

        final flyProgress = t < impactT
            ? Curves.easeInQuad.transform(t / impactT)
            : 1.0;

        final x = widget.start.dx + dx * flyProgress;
        final y = widget.start.dy + dy * flyProgress;

        final cometSize = widget.tileWidth * 1.1;

        final headLead = cometSize * 0.55;
        final drawX = x - cos(travelAngle) * headLead;
        final drawY = y - sin(travelAngle) * headLead;

        final postImpact = (t - impactT).clamp(0.0, 1.0);
        final cometOpacity = t < impactT
            ? 1.0
            : (1.0 - postImpact / 0.25).clamp(0.0, 1.0);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ParticleCanvPainter(_particles, isCircular: false),
              ),
            ),
            Positioned(
              left: drawX - cometSize / 2,
              top: drawY - cometSize / 2,
              width: cometSize,
              height: cometSize,
              child: Opacity(
                opacity: cometOpacity,
                child: Transform.rotate(
                  angle: travelAngle - 3 * pi / 4,
                  child: EmojiWidget.svg(emoji: Emojis.comet, size: cometSize),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
