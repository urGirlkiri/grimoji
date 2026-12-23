import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:uuid/uuid.dart';

class Tile {
  final String id;

  TileCoordinate coordinate;
  TileCoordinate? hintPartner;

  GameEmoji emoji;
  GameEmoji? morphTarget;

  EmojiBehavior? behavior;

  bool isTriggered = false;
  bool isExploding = false;

  bool isMerging = false;
  bool isMergePoint = false;

  bool isTransmuting = false;

  bool isSwallowTrigger = false;
  bool isSwallowTarget = false;
  bool isSwallowConsumed = false;

  bool isLineClearTrigger = false;
  bool isLineClearTarget = false;

  bool isRowClearTrigger = false;
  bool isColClearTrigger = false;

  bool isWheelTrigger = false;
  bool isWheelOrigin = false;

  bool isGhostTrigger = false;
  bool isGhostOrigin = false;
  bool isGhostTarget = false;

  bool isGhostPowerup = false;
  bool isGhostBombTarget = false;
  bool isGhostPoleTarget = false;

  bool isPowerupTarget = false;
  bool isBloodTarget = false;
  bool isTestTubeTarget = false;

  bool hasTargetFlown = false;
  bool isFlying = false;
  bool isAbducted = false;

  bool isCollectiblePowerup = false;
  bool hasPowerupFlown = false;

  bool isHinting = false;

  bool isShuffling = false;
  bool isClownShuffling = false;

  double cometHeat = 0.0;
  double cometPushX = 0.0;
  double cometPushY = 0.0;
  bool cometConsumed = false;

  Tile({
    required this.coordinate,
    required this.emoji,
    String? id,
    this.behavior,
  }) : id = id ?? const Uuid().v4();

  Tile copyWith({
    TileCoordinate? coordinate,
    GameEmoji? emoji,
    EmojiBehavior? behavior,
  }) {
    final newTile = Tile(
      id: id,
      coordinate: coordinate ?? this.coordinate,
      emoji: emoji ?? this.emoji,
      behavior: behavior ?? this.behavior,
    );

    newTile.isExploding = isExploding;
    newTile.isTriggered = isTriggered;

    newTile.isMerging = isMerging;
    newTile.isMergePoint = isMergePoint;

    newTile.isTransmuting = isTransmuting;
    newTile.morphTarget = morphTarget;

    newTile.hasTargetFlown = hasTargetFlown;
    newTile.isFlying = isFlying;
    newTile.isAbducted = isAbducted;

    newTile.isCollectiblePowerup = isCollectiblePowerup;
    newTile.hasPowerupFlown = hasPowerupFlown;

    newTile.isHinting = isHinting;
    newTile.hintPartner = hintPartner;

    newTile.isSwallowTarget = isSwallowTarget;
    newTile.isSwallowTrigger = isSwallowTrigger;
    newTile.isSwallowConsumed = isSwallowConsumed;

    newTile.isLineClearTrigger = isLineClearTrigger;
    newTile.isLineClearTarget = isLineClearTarget;
    newTile.isRowClearTrigger = isRowClearTrigger;
    newTile.isColClearTrigger = isColClearTrigger;

    newTile.isGhostTrigger = isGhostTrigger;
    newTile.isGhostOrigin = isGhostOrigin;
    newTile.isGhostTarget = isGhostTarget;
    newTile.isGhostOrigin = isGhostOrigin;
    newTile.isGhostPowerup = isGhostPowerup;
    newTile.isGhostBombTarget = isGhostBombTarget;
    newTile.isGhostPoleTarget = isGhostPoleTarget;

    newTile.isPowerupTarget = isPowerupTarget;
    newTile.isBloodTarget = isBloodTarget;
    newTile.isTestTubeTarget = isTestTubeTarget;

    newTile.isShuffling = isShuffling;
    newTile.isClownShuffling = isClownShuffling;

    newTile.cometHeat = cometHeat;
    newTile.cometPushX = cometPushX;
    newTile.cometPushY = cometPushY;
    newTile.cometConsumed = cometConsumed;

    return newTile;
  }

  void reset() {
    isExploding = false;
    isTriggered = false;

    isMerging = false;
    isMergePoint = false;

    isTransmuting = false;
    morphTarget = null;

    hasTargetFlown = false;
    isFlying = false;
    isAbducted = false;

    isCollectiblePowerup = false;
    hasPowerupFlown = false;

    isHinting = false;
    hintPartner = null;

    isSwallowTarget = false;
    isSwallowTrigger = false;
    isSwallowConsumed = false;

    isLineClearTrigger = false;
    isLineClearTarget = false;
    isRowClearTrigger = false;
    isColClearTrigger = false;

    isWheelTrigger = false;
    isWheelOrigin = false;

    isGhostTrigger = false;
    isGhostOrigin = false;
    isGhostTarget = false;
    isGhostOrigin = false;
    isGhostPowerup = false;
    isGhostBombTarget = false;
    isGhostPoleTarget = false;

    isPowerupTarget = false;
    isBloodTarget = false;
    isTestTubeTarget = false;

    isShuffling = false;
    isClownShuffling = false;

    cometHeat = 0.0;
    cometPushX = 0.0;
    cometPushY = 0.0;
    cometConsumed = false;
  }

  void clearBehavior() {
    behavior = null;
  }

  @override
  String toString() =>
      'Tile(${coordinate.row}, ${coordinate.col}: ${emoji.visual})';
}
