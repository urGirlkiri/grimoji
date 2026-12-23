import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';

class BloodDropEffect extends BoardEffect {
  final TileCoordinate coord;

  BloodDropEffect({required this.coord}) : super();
}
