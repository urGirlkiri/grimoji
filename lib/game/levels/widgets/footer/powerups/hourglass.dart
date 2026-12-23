import 'package:material_ui/material_ui.dart';
import 'package:grimoji/config/powerups.dart';
import 'package:grimoji/game/levels/managers/time.dart';
import 'package:grimoji/game/levels/models/powerup_handler.dart';
import 'package:grimoji/game/levels/state.dart';

class HourglassHandler implements PowerupHandler {
  @override
  Future<void> execute(
    BuildContext context,
    Powerup powerup,
    LevelState levelState,
  ) async {
    levelState.addTime(TimeManager.timeBonus);
  }
}
