import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/mechanics/match3/board/effect/models/board_effect.dart';

class TimeBonusEffect extends BoardEffect {
  final Offset position;
  final int amount;

  TimeBonusEffect({
    required this.position,
    required this.amount,
  }) : super();
}
