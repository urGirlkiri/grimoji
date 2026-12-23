import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';

class CometEffect extends BoardEffect {
  final TileCoordinate coord;

  CometEffect({required this.coord}) : super();
}
