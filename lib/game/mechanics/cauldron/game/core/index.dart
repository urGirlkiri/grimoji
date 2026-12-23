import 'dart:async';

import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:grimoji/game/audio/audio_controller.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/constants.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/container/camera.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/container/front.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/container/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_dropper/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_dropper/line.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_dropper/mixin.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_spawner/emoji.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_spawner/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/merge_manager/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/score_tracker/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/world_physics.dart';
import 'package:grimoji/game/mechanics/cauldron/game/sensors/inside_landing.dart';
import 'package:grimoji/game/mechanics/cauldron/game/sensors/out_of_bounds.dart';
import 'package:grimoji/game/mechanics/cauldron/game/sensors/overflow_sensor/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/state.dart';
import 'package:material_ui/material_ui.dart' hide PointerMoveEvent;

class CauldronGame extends Forge2DGame
    with TapCallbacks, PointerMoveCallbacks, DragCallbacks, DropInput {
  final ColorScheme colorScheme;
  final double globalScale;
  final BuildContext context;
  final CauldronState gameState;
  final AudioController audio;

  late final OverflowSensor _overflowSensor;
  late final EmojiSpawner _spawner;
  late final PredictionLine predictionLine;
  late final ScoreTracker scoreTracker;
  late final MergeManager mergeManager;

  @override
  late final EmojiDropper dropper;

  CauldronGame({
    required this.context,
    required this.colorScheme,
    required this.globalScale,
    required this.gameState,
    required this.audio,
  }) : super(world: WorldPhysics(), gravity: Vector2(0, 30));

  void reset() {
    (world as WorldPhysics).resetAccumator();

    final emojis = world.children.whereType<EmojiBody>().toList();
    for (final emoji in emojis) {
      emoji.removeFromParent();
    }

    scoreTracker.reset();
    mergeManager.reset();
    gameState.reset();

    _overflowSensor.reset();
    _spawner.reset();

    _spawner.rollNextEmoji();

    resumeEngine();
  }

  @override
  Color backgroundColor() {
    return Colors.transparent;
  }

  @override
  FutureOr<void> onLoad() async {
    await super.onLoad();

    _spawner = EmojiSpawner(gameState: gameState);
    _overflowSensor = OverflowSensor(gameState: gameState);

    predictionLine = PredictionLine();
    dropper = EmojiDropper(predictionLine: predictionLine, spawner: _spawner);
    mergeManager = MergeManager(gameState: gameState, audio: audio);
    scoreTracker = ScoreTracker(
      gameState: gameState,
      escapePenalty: () => mergeManager.escapePenalty,
    );

    await world.add(
      CauldronBack(worldSize: cauldronWorldSize, position: Vector2(0, 0.5)),
    );

    await world.add(predictionLine);
    await world.add(dropper);
    await world.add(mergeManager);

    await world.add(_overflowSensor);
    await world.add(_spawner);

    await world.add(
      CauldronFront(
        worldSize: cauldronWorldSize,
        worldPosition: Vector2(0, 0.5),
      ),
    );

    await world.add(OutOfBoundsSensor(scoreTracker: scoreTracker));
    await world.add(InsideLandingSensor(scoreTracker: scoreTracker));

    _spawner.rollNextEmoji();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    fitCauldronCamera(camera, size, cauldronWorldSize);
  }
}
