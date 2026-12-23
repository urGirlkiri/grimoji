import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/processors/effects/models/ghost_trigger_event.dart';

class GhostDiveEffect extends BoardEffect {
  final TileCoordinate origin;
  final TileCoordinate target;
  final TileCoordinate? powerupOrigin;
  final GhostPowerup powerup;
  final bool? isPoleHorizontal;
  final bool isHaunting;
  final List<TileCoordinate> wanderPath;

  GhostDiveEffect({
    required this.origin,
    required this.target,
    this.powerupOrigin,
    this.powerup = GhostPowerup.none,
    this.isPoleHorizontal,
    this.isHaunting = false,
    this.wanderPath = const [],
  }) : super();
}
