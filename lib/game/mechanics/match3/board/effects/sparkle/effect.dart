import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';

class SparkleEffect extends BoardEffect {
  final Offset position;
  SparkleEffect({required this.position}) : super();
}
