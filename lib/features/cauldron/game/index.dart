import 'dart:async';

import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:grimoji/app/theme/palette.dart';
import 'package:grimoji/features/cauldron/game/core/container/camera.dart';
import 'package:grimoji/features/cauldron/game/core/container/front.dart';
import 'package:grimoji/features/cauldron/game/core/container/index.dart';
import 'package:grimoji/features/cauldron/game/core/emoji_spawner/emoji.dart';
import 'package:grimoji/features/cauldron/game/core/emoji_spawner/index.dart';
import 'package:grimoji/features/cauldron/game/core/merge_rules/emoji_merge.dart';
import 'package:grimoji/features/cauldron/game/core/prediction_line.dart';
import 'package:grimoji/features/cauldron/game/core/world_physics.dart';
import 'package:grimoji/features/cauldron/game/sensors/inside_landing.dart';
import 'package:grimoji/features/cauldron/game/sensors/out_of_bounds.dart';
import 'package:grimoji/features/cauldron/game/sensors/overflow_sensor/index.dart';
import 'package:grimoji/features/cauldron/game/state.dart';
import 'package:material_ui/material_ui.dart' hide PointerMoveEvent;

class CauldronGame extends Forge2DGame
    with TapCallbacks, PointerMoveCallbacks, DragCallbacks {
  final ColorScheme colorScheme;
  final double globalScale;
  final BuildContext context;
  final CauldronState gameState;
  final Set<EmojiBody> _scoredInside = {};

  late final OverflowSensor _overflowSensor;
  late final EmojiSpawner _spawner;
  late final PredictionLine predictionLine;

  static final Vector2 worldCauldronSize = Vector2(10.5125, 9.573);
  static const double overflowPosition = -6;

  static const double minDropX = -4.5;
  static const double maxDropX = 4.5;

  static const double dropSpawnY = -4.5;
  static const double cauldronBottomY = 4.1;
  static const bool showHalfLine = false;

  bool isAuto = false;
  bool _isHolding = false;

  double _autoDropTimer = 0.0;
  final double _autoDropInterval = 0.2;

  int _mergeCount = 0;
  double _mergeElapsed = 0;

  ({EmojiBody first, EmojiBody second, EmojiMerge merge})? _pendingMerge;

  CauldronGame({
    required this.context,
    required this.colorScheme,
    required this.globalScale,
    required this.gameState,
  }) : super(world: WorldPhysics(), gravity: Vector2(0, 30)) {
    debugMode = false;
  }

  int get mergeCount => _mergeCount;
  int get outsidePenalty => _mergeCount * 10;

  void reset() {
    (world as WorldPhysics).resetAccumator();

    final emojis = world.children.whereType<EmojiBody>().toList();
    for (final emoji in emojis) {
      emoji.removeFromParent();
    }

    _pendingMerge = null;
    _mergeElapsed = 0;
    _mergeCount = 0;

    _scoredInside.clear();
    _overflowSensor.reset();
    _spawner.reset();

    gameState.reset();
    _spawner.rollNextEmoji();

    resumeEngine();
  }

  void fellOutside(EmojiBody emoji) {
    if (_scoredInside.contains(emoji)) {
      _scoredInside.remove(emoji);
      gameState.subtractScore(outsidePenalty);
    }

    emoji.removeFromParent();
  }

  void fellInside(EmojiBody emoji) {
    if (!_scoredInside.contains(emoji)) {
      _scoredInside.add(emoji);
    }
  }

  void mergeEmojis(EmojiBody first, EmojiBody second, EmojiMerge merge) {
    if (gameState.isGameOver ||
        _pendingMerge != null ||
        first.isMerging ||
        second.isMerging ||
        first.isDisposed ||
        second.isDisposed ||
        !first.isMounted ||
        !second.isMounted) {
      return;
    }

    _pendingMerge = (first: first, second: second, merge: merge);
    _mergeElapsed = 0;

    var direction = second.body.position - first.body.position;
    if (direction.length2 < 0.0001) direction = Vector2(0, -1);

    first.setMergeDirection(direction);
    second.setMergeDirection(first.body.position - second.body.position);
  }

  void _processPendingMerge(double dt) {
    final pending = _pendingMerge;
    if (pending == null) return;

    if (pending.first.isDisposed ||
        pending.second.isDisposed ||
        !pending.first.isMounted ||
        !pending.second.isMounted) {
      _pendingMerge = null;
      return;
    }

    _mergeElapsed += dt;
    if (_mergeElapsed < EmojiBody.mergeDuration) return;

    final midpoint =
        (pending.first.body.position + pending.second.body.position) * 0.5;

    world.add(
      EmojiBody(
        initialPosition: midpoint,
        emoji: pending.merge.result,
        scaleFactor: pending.merge.sizeScale,
      ),
    );

    pending.first.removeFromParent();
    pending.second.removeFromParent();

    _pendingMerge = null;
    _mergeElapsed = 0;
    _mergeCount++;

    gameState.addScore(pending.merge.points);
  }

  @override
  Color backgroundColor() {
    return Colors.transparent;
  }

  @override
  FutureOr<void> onLoad() async {
    await super.onLoad();

    predictionLine = PredictionLine();

    await world.add(
      CauldronBack(worldSize: worldCauldronSize, position: Vector2(0, 0.5)),
    );

    await world.add(predictionLine);

    _spawner = EmojiSpawner(gameState: gameState);
    await world.add(_spawner);
    _spawner.rollNextEmoji();

    _overflowSensor = OverflowSensor(
      sensorPosition: Vector2(0, overflowPosition),
      size: Vector2(worldCauldronSize.x - 3, 0.1),
      lineColor: palette.crimson,
      onGameOver: () {
        gameState.setGameOver();
        pauseEngine();
      },
    );
    await world.add(_overflowSensor);

    await world.add(
      CauldronFront(
        worldSize: worldCauldronSize,
        worldPosition: Vector2(0, 0.5),
      ),
    );

    await world.add(OutOfBoundsSensor());
    await world.add(InsideLandingSensor());
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    fitCauldronCamera(camera, size, worldCauldronSize);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _processPendingMerge(dt);

    if (isAuto && _isHolding) {
      _autoDropTimer += dt;
      if (_autoDropTimer >= _autoDropInterval) {
        _autoDropTimer = 0;
        if (predictionLine.start != null) {
          _spawner.spawn(Vector2(predictionLine.start!.x, dropSpawnY));
        }
      }
    }
  }

  void _updateDropPosition(Vector2 screenPosition) {
    final worldPosition = camera.globalToLocal(screenPosition);
    final clampedX = worldPosition.x.clamp(minDropX, maxDropX);

    predictionLine.updateLine(
      Vector2(clampedX, dropSpawnY),
      Vector2(clampedX, cauldronBottomY + (showHalfLine ? 2.5 : 0)),
    );
  }

  @override
  void onPointerMove(PointerMoveEvent event) {
    _updateDropPosition(event.canvasPosition);
    super.onPointerMove(event);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    _updateDropPosition(event.canvasEndPosition);
    super.onDragUpdate(event);
  }

  @override
  void onTapDown(TapDownEvent event) {
    _updateDropPosition(event.canvasPosition);
    _isHolding = isAuto;
    if (isAuto && predictionLine.start != null) {
      _autoDropTimer = 0;
      _spawner.spawn(Vector2(predictionLine.start!.x, dropSpawnY));
    }
    super.onTapDown(event);
  }

  @override
  void onTapUp(TapUpEvent event) {
    _updateDropPosition(event.canvasPosition);
    if (!isAuto && predictionLine.start != null) {
      _spawner.spawn(Vector2(predictionLine.start!.x, dropSpawnY));
    }
    _isHolding = false;
    super.onTapUp(event);
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    _isHolding = false;
    _autoDropTimer = 0;
    super.onTapCancel(event);
  }

  @override
  void onDragStart(DragStartEvent event) {
    _updateDropPosition(event.canvasPosition);
    _isHolding = isAuto;
    if (isAuto && predictionLine.start != null) {
      _autoDropTimer = 0;
      _spawner.spawn(Vector2(predictionLine.start!.x, dropSpawnY));
    }
    super.onDragStart(event);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    if (!isAuto && predictionLine.start != null) {
      _spawner.spawn(Vector2(predictionLine.start!.x, dropSpawnY));
    }
    _isHolding = false;
    _autoDropTimer = 0;
    super.onDragEnd(event);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    _isHolding = false;
    _autoDropTimer = 0;
    super.onDragCancel(event);
  }
}
