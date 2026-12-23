import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';

class LineClearEffect extends BoardEffect {
  final int row;
  final int col;
  final bool isHorizontal;

  LineClearEffect({
    required this.row,
    required this.col,
    required this.isHorizontal,
  }) : super();
}
