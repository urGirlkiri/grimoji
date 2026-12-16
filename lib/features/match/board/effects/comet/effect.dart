import 'package:grimoji/features/match/board/effect/models/board_effect.dart';
import 'package:grimoji/features/match/models/coordinate.dart';

class CometEffect extends BoardEffect {
  final TileCoordinate coord;

  CometEffect({required this.coord}) : super();
}
