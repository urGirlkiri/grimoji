import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_svg/svg.dart';
import 'package:grimoji/game/audio/sounds/sfx.dart';
import 'package:grimoji/game/levels/state.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/ufo/analyzer.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/animation/abducted_emoji.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/animation/u_f_o_beam.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/effect.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam_type.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/keyframe.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class UFOAnimation extends StatefulWidget {
  final UFOEffect effect;
  final double tileWidth;
  final double tileHeight;

  const UFOAnimation({
    super.key,
    required this.effect,
    required this.tileWidth,
    required this.tileHeight,
  });

  @override
  State<UFOAnimation> createState() => _UFOAnimationState();
}

class _UFOAnimationState extends State<UFOAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final Set<int> _beamImpactsCalled = {};
  final List<BeamAnimation> _activeBeams = [];
  final List<AbductedEmojiWidget> _activeAbductions = [];
  Timer? _readinessTimer;
  bool _wasProcessing = false;
  bool _replanInFlight = false;
  bool _departureSfxPlayed = false;

  double get _departureStartT {
    final totalMs = _controller.duration!.inMilliseconds;
    var endMs = 0;
    for (int i = 0; i < widget.effect.targets.length; i++) {
      final holdMs =
          (widget.effect.beamTypes[i] == UFOBeamType.abduct
              ? ufoAbductDuration.inMilliseconds
              : 0) +
          100;
      final hoverEndMs =
          widget.effect.beamDelays[i].inMilliseconds +
          ufoBeamDuration.inMilliseconds +
          holdMs;
      if (hoverEndMs > endMs) endMs = hoverEndMs;
    }
    return endMs / totalMs;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: ufoFlyDuration);
    _controller.addListener(_onTick);
    _controller.addStatusListener(_onStatus);
    _controller.forward();
    _readinessTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _checkBoardReady(),
    );
  }

  void _checkBoardReady() {
    if (!mounted) return;

    final levelState = context.read<LevelState>();
    final processing = levelState.gameState.isProcessing;
    final hasPendingBeams =
        _beamImpactsCalled.length < widget.effect.targets.length;

    if (hasPendingBeams || _controller.isAnimating) {
      widget.effect.onExtend?.call();
    }

    if (processing && hasPendingBeams) {
      _wasProcessing = true;
      if (_controller.isAnimating) _controller.stop();
      return;
    }

    if (_wasProcessing && hasPendingBeams) {
      _wasProcessing = false;
      _replanRemainingBeams();
    }

    if (!_controller.isAnimating && _controller.value < 1.0) {
      _controller.forward();
    }
  }

  Future<void> _replanRemainingBeams() async {
    if (_replanInFlight || !mounted) return;
    _replanInFlight = true;

    try {
      var firstPending = 0;
      while (firstPending < widget.effect.targets.length &&
          _beamImpactsCalled.contains(firstPending)) {
        firstPending++;
      }
      final remaining = widget.effect.targets.length - firstPending;
      if (remaining <= 0) return;

      final levelState = context.read<LevelState>();
      final plan = await UFOAnalyzer.analyzeBoard(
        grid: levelState.boardManager.gridTiles,
        targetEmoji: levelState.level.targetEmoji,
      );
      if (!mounted) return;

      for (int j = 0; j < remaining; j++) {
        final idx = firstPending + j;
        if (j < plan.targets.length) {
          widget.effect.targets[idx] = plan.targets[j];
          widget.effect.beamTypes[idx] = plan.beamTypes[j];
        }
        if (idx < widget.effect.tileIds.length) {
          widget.effect.tileIds[idx] = j < plan.tileIds.length
              ? plan.tileIds[j]
              : '';
        }
      }
    } finally {
      _replanInFlight = false;
    }
  }

  TileCoordinate? _resolveTargetCoord(int index) {
    final tileIds = widget.effect.tileIds;
    if (index >= tileIds.length || tileIds[index].isEmpty) {
      return widget.effect.targets[index];
    }

    final grid = context.read<LevelState>().boardManager.gridTiles;
    for (final row in grid) {
      for (final tile in row) {
        if (tile.id == tileIds[index]) {
          return TileCoordinate(
            row: tile.coordinate.row,
            col: tile.coordinate.col,
          );
        }
      }
    }
    return null;
  }

  void _onTick() {
    final t = _controller.value;
    final totalDuration = _controller.duration!.inMilliseconds;
    final isProcessing = context.read<LevelState>().gameState.isProcessing;

    for (int i = 0; i < widget.effect.targets.length; i++) {
      final beamLandTime =
          widget.effect.beamDelays[i].inMilliseconds / totalDuration;

      if (!_beamImpactsCalled.contains(i) &&
          t >= beamLandTime &&
          !isProcessing &&
          !_replanInFlight) {
        _beamImpactsCalled.add(i);
        _spawnBeamEffect(
          i,
          widget.effect.targets[i],
          widget.effect.beamTypes[i],
        );

        Future.delayed(ufoBeamDuration, () {
          if (!mounted) return;
          final resolved = _resolveTargetCoord(i);
          if (resolved == null) return;
          context.read<LevelState>().impactUFOBeam(
            i,
            resolved,
            widget.effect.beamTypes[i],
          );
        });
      }
    }

    if (!_departureSfxPlayed && t >= _departureStartT) {
      _departureSfxPlayed = true;
      context.read<LevelState>().audio.playSfx(Sfx.ufoFlight);
    }

    _activeBeams.removeWhere((beam) => beam.isComplete);
    for (final beam in _activeBeams) {
      beam.update(t);
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      if (mounted) context.read<LevelState>().completePowerupAnimation();
    }
  }

  void _spawnBeamEffect(
    int beamIndex,
    TileCoordinate target,
    UFOBeamType beamType,
  ) {
    final resolved = _resolveTargetCoord(beamIndex);
    if (resolved == null) return;
    target = resolved;

    final stepX = widget.tileWidth + tileSpacingGap;
    final stepY = widget.tileHeight + tileSpacingGap;

    final targetX = (target.col * stepX) + (widget.tileWidth / 2);
    final targetY = (target.row * stepY) + (widget.tileHeight / 2);
    final ufoY = -widget.tileHeight * 0.2;
    final ufoSize = widget.tileWidth * 0.8;
    final ufoCenterY = (-widget.tileHeight * 0.2) + (ufoSize / 2);

    if (beamType == UFOBeamType.explosive) {
      context.read<LevelState>().audio.playSfx(Sfx.ufoBeam);
    }

    _activeBeams.add(
      BeamAnimation(
        targetX: targetX,
        targetY: targetY,
        ufoY: ufoY,
        abductEndY: beamType == UFOBeamType.abduct ? ufoCenterY : targetY,
        beamType: beamType,
        startTime: _controller.value,
      ),
    );

    if (beamType == UFOBeamType.abduct) {
      final levelState = context.read<LevelState>();
      final tile = levelState.boardManager.gridTiles[target.row][target.col];

      late final AbductedEmojiWidget abductWidget;
      abductWidget = AbductedEmojiWidget(
        key: ValueKey('abduct_$beamIndex'),
        emoji: tile.morphTarget ?? tile.emoji,
        startX: targetX,
        startY: targetY,
        endX: targetX,
        endY: ufoCenterY,
        size: widget.tileWidth * 0.7,
        onComplete: () {
          if (mounted) {
            setState(() => _activeAbductions.remove(abductWidget));
          }
        },
      );
      _activeAbductions.add(abductWidget);
    }
  }

  @override
  void dispose() {
    _readinessTimer?.cancel();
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
        final ufoSize = widget.tileWidth * 0.8;
        final boardWidth = widget.tileWidth * BoardManager.cols;
        final stepX = widget.tileWidth + tileSpacingGap;
        final ufoY = -widget.tileHeight * 0.2;

        List<UfoKeyframe> keyframes = [UfoKeyframe(0.0, -ufoSize)];

        final totalMs = _controller.duration!.inMilliseconds;
        final beamSpan = ufoBeamDuration.inMilliseconds / totalMs;

        for (int i = 0; i < widget.effect.targets.length; i++) {
          final target = widget.effect.targets[i];
          final resolved = _resolveTargetCoord(i);
          final hoverCol = (resolved ?? target).col;
          final targetCenterX = (hoverCol * stepX) + (widget.tileWidth / 2);
          final ufoHoverX = targetCenterX - (ufoSize / 2);

          final centerT = widget.effect.beamDelays[i].inMilliseconds / totalMs;

          final isAbduct = widget.effect.beamTypes[i] == UFOBeamType.abduct;
          final holdMs =
              (isAbduct ? ufoAbductDuration.inMilliseconds : 0) + 100;
          final hoverEndT = centerT + beamSpan + (holdMs / totalMs);

          keyframes.add(UfoKeyframe(max(0.0, centerT - 0.05), ufoHoverX));
          keyframes.add(UfoKeyframe(min(1.0, hoverEndT), ufoHoverX));
        }

        keyframes.add(UfoKeyframe(1.0, boardWidth + ufoSize));
        keyframes.sort((a, b) => a.t.compareTo(b.t));

        double ufoX = 0.0;
        for (int i = 0; i < keyframes.length - 1; i++) {
          if (t >= keyframes[i].t && t <= keyframes[i + 1].t) {
            final progress =
                (t - keyframes[i].t) / (keyframes[i + 1].t - keyframes[i].t);
            ufoX = ui.lerpDouble(
              keyframes[i].x,
              keyframes[i + 1].x,
              Curves.easeInOut.transform(progress),
            )!;
            break;
          }
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            ..._activeBeams.map(
              (beam) => UFOBeam(
                beam: beam,
                tileWidth: widget.tileWidth,
                tileHeight: widget.tileHeight,
              ),
            ),
            ..._activeAbductions,
            Positioned(
              left: ufoX,
              top: ufoY,
              width: ufoSize * 2,
              height: ufoSize * 2,
              child: Transform.rotate(
                angle: sin(t * pi * 2) * 0.1,
                child: SvgPicture.asset(
                  'assets/emojis/svg/ufo.svg',
                  width: ufoSize,
                  height: ufoSize,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
