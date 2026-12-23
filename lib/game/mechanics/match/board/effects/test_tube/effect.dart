import 'package:grimoji/game/mechanics/match/board/effect/models/board_effect.dart';
import 'package:grimoji/game/mechanics/match/models/coordinate.dart';

class TestTubeEffect extends BoardEffect {
  final TileCoordinate coord;

  TestTubeEffect({required this.coord}) : super();
}
