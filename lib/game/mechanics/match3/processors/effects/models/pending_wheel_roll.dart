import 'package:grimoji/game/mechanics/match3/board/effects/wheel_roll/effect.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';

class PendingWheelRoll {
  final RollEffect effect;
  final TileCoordinate origin;

  PendingWheelRoll({required this.effect, required this.origin});
}
