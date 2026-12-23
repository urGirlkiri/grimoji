import 'dart:math';

import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/levels/state.dart';
import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/tile/tile_v_f_x/painter.dart';
import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/tile/tile_v_f_x/poop_smoke/painter.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/models/particle.dart';
import 'package:grimoji/widgets/custom/emoji_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CometAnimation extends StatefulWidget {
  final TileCoordinate coord;
  final Offset start;
  final Offset target;
  final double tileWidth;
  final double tileHeight;
  final Map<TileCoordinate, Offset> blastTiles;

  static const sparkleColor = Color(0xFFFFFF8D);

  static const fireColors = [
    Color(0xFFFF6D00),
    Color(0xFFFF9100),
    Color(0xFFFFC400),
    Color(0xFFFFFF8D),
  ];

  static const smokeColors = [
    Color(0xFF4E342E), // dark warm brown
    Color(0xFF6D4C41), // brown
    Color(0xFF8D6E63), // warm grey-brown
    Color(0xFF616161), // neutral grey
    Color(0xFFFF9100), // sparse ember fleck
  ];

  const CometAnimation({
    super.key,
    required this.coord,
    required this.start,
    required this.target,
    required this.tileWidth,
    required this.tileHeight,
    required this.blastTiles,
  });

  @override
  State<CometAnimation> createState() => _CometAnimationState();
}

class _CometAnimationState extends State<CometAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _impactCalled = false;
  bool _blastCalled = false;

  double _lastT = 0.0;

  final List<GridParticle> _particles = [];
  final List<GridParticle> _smoke = [];
  final Random _random = Random();

  double get _impactT =>
      cometFlyDuration.inMilliseconds / cometTotalDuration.inMilliseconds;

  double get _blastT =>
      (cometFlyDuration + cometHotPhase).inMilliseconds /
      cometTotalDuration.inMilliseconds;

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
    final dt = t - _lastT;
    _lastT = t;

    if (t < _impactT) {
      _emitTrail();
      _emitFire(t);
    }

    if (!_impactCalled && t >= _impactT) {
      _impactCalled = true;
    }

    if (_impactCalled && !_blastCalled) {
      final heatT = ((t - _impactT) / (_blastT - _impactT)).clamp(0.0, 1.0);
      final heat = 0.6 + 0.4 * heatT;

      final pushes = <TileCoordinate, Offset>{};

      for (final c in widget.blastTiles.keys) {
        final dr = c.row - widget.coord.row;
        final dc = c.col - widget.coord.col;
        final dist = sqrt(dr * dr + dc * dc);

        const maxPush = 18.0;

        pushes[c] = dist == 0
            ? Offset.zero
            : Offset(dc / dist, dr / dist) * heatT * maxPush;
      }
      context.read<LevelState>().scorchBlastTiles(pushes, heat);
    }

    if (!_blastCalled && t >= _blastT) {
      _blastCalled = true;
      _spawnSmoke();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<LevelState>().impactComet(widget.coord);
      });
    }

    for (final p in _particles) {
      p.update(dt, gravity: 60.0, drag: 0.94);
    }
    for (final p in _smoke) {
      p.update(dt, gravity: -60.0, drag: 0.96);
      p.size *= 1.015;
    }
    _particles.removeWhere((p) => p.life <= 0);
    _smoke.removeWhere((p) => p.life <= 0);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      if (mounted) context.read<LevelState>().completePowerupAnimation();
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
      y - sin(travelAngle) * headLead,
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

  void _spawnSmoke() {
    for (final o in widget.blastTiles.values) {
      final cx = o.dx + widget.tileWidth / 2;
      final cy = o.dy + widget.tileHeight / 2;
      for (var i = 0; i < 6; i++) {
        final angle = _random.nextDouble() * 2 * pi;
        final speed = 15 + _random.nextDouble() * 40;
        _smoke.add(
          GridParticle(
            x: cx + cos(angle) * speed * 0.3,
            y: cy + sin(angle) * speed * 0.3,
            vx: cos(angle) * speed * 0.5,
            vy: -25 - _random.nextDouble() * 55,
            size: 7 + _random.nextDouble() * 10,
            color:
                CometAnimation.smokeColors[_random.nextInt(
                  CometAnimation.smokeColors.length,
                )],
            maxLife: 0.7 + _random.nextDouble() * 0.6,
          ),
        );
      }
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

        final heatT = t < _impactT
            ? Curves.easeIn.transform(t / _impactT)
            : 1.0;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ParticleCanvPainter(_particles, isCircular: true),
              ),
            ),

            Positioned.fill(child: CustomPaint(painter: SmokePainter(_smoke))),

            Positioned(
              left: pos.dx - cometSize / 2,
              top: pos.dy - cometSize / 2,
              width: cometSize,
              height: cometSize,
              child: Opacity(
                opacity: cometOpacity,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Color.lerp(
                      CometAnimation.fireColors[2],
                      palette.crimson,
                      heatT,
                    )!,
                    BlendMode.srcATop,
                  ),
                  child: Transform.rotate(
                    angle: travelAngle - 3 * pi / 4,
                    child: EmojiWidget.svg(
                      emoji: Emojis.comet,
                      size: cometSize,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
