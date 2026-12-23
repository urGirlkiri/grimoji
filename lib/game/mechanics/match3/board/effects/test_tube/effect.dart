import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';

class TestTubeEffect extends BoardEffect {
  final TileCoordinate coord;

  TestTubeEffect({required this.coord}) : super();
}
