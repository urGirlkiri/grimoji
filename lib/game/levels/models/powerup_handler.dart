import 'package:material_ui/material_ui.dart';
import 'package:grimoji/config/powerups.dart';
import 'package:grimoji/game/levels/state.dart';

abstract class PowerupHandler {
  Future<void> execute(
    BuildContext context,
    Powerup powerup,
    LevelState levelState,
  );
}
