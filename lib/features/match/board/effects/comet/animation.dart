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
  final List<Offset> blastTiles;

  static const sparkleColor = Color(0xFFFFFF8D);

  static const fireColors = [
    Color(0xFFFF6D00),
    Color(0xFFFF9100),
    Color(0xFFFFC400),
    Color(0xFFFFFF8D),
  ];

  const CometAnimation({
    super.key,
    required this.coord,
    required this.start,
    required this.target,
    required this.tileWidth,
    required this.blastTiles,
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

    if (t < _impactT) {
      _emitTrail();
      _emitFire(t);
    }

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
        p.update(dt, gravity: 60.0, drag: 0.94);
      }
      _particles.removeWhere((p) => p.life <= 0);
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
          color: _random.nextBool()
              ? CometAnimation.fireColors[0]
              : CometAnimation.fireColors[1],
          maxLife: 0.4 + _random.nextDouble() * 0.4,
        ),
      );
    }
  }

  Offset _cometPosition(double t) {
    final dx = widget.target.dx - widget.start.dx;
    final dy = widget.target.dy - widget.start.dy;

    final flyProgress = t < _impactT
        ? Curves.easeInQuad.transform(t / _impactT)
        : 1.0;

    final x = widget.start.dx + dx * flyProgress;
    final y = widget.start.dy + dy * flyProgress;

    final travelAngle = atan2(dy, dx);
    final headLead = widget.tileWidth * 1.1 * 0.55;

    return Offset(
      x - cos(travelAngle) * headLead,
      y - cos(travelAngle) * headLead,
    );
  }

  void _emitTrail() {
    final head = _cometPosition(_controller.value);
    for (var i = 0; i < 2; i++) {
      _particles.add(
        GridParticle(
          x: head.dx + (_random.nextDouble() - 0.5) * widget.tileWidth * 0.35,
          y: head.dy + (_random.nextDouble() - 0.5) * widget.tileWidth * 0.35,
          vx: (_random.nextDouble() - 0.5) * 60,
          vy: (_random.nextDouble() - 0.5) * 60,
          size: 1.5 + _random.nextDouble() * 2.0,
          color: _random.nextBool()
              ? palette.trueWhite
              : CometAnimation.sparkleColor,
          maxLife: 0.35 + _random.nextDouble() * 0.25,
        ),
      );
    }
  }

  void _emitFire(double t) {
    final flyProgress = Curves.easeInQuad.transform(t / _impactT);
    final head = _cometPosition(t);
    final count = 1 + (flyProgress * 3).floor();

    for (var i = 0; i < count; i++) {
      _particles.add(
        GridParticle(
          x: head.dx + (_random.nextDouble() - 0.5) * 8,
          y: head.dy + (_random.nextDouble() - 0.5) * 8,
          vx: (_random.nextDouble() - 0.5) * 8,
          vy: -30 - _random.nextDouble() * 60,
          size: (1.5 + _random.nextDouble() * 4) * (0.6 + flyProgress * 0.7),
          color: CometAnimation
              .fireColors[_random.nextInt(CometAnimation.fireColors.length)],
          maxLife: 0.25 + _random.nextDouble() * 0.3,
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

        final pos = _cometPosition(t);

        final cometSize = widget.tileWidth * 1.1;

        final postImpact = (t - impactT).clamp(0.0, 1.0);
        final cometOpacity = t < impactT
            ? 1.0
            : (1.0 - postImpact / 0.25).clamp(0.0, 1.0);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ParticleCanvPainter(_particles, isCircular: true),
              ),
            ),
            Positioned(
              left: pos.dx - cometSize / 2,
              top: pos.dy - cometSize / 2,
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
