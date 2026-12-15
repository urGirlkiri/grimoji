import 'package:flutter/src/widgets/framework.dart';
import 'package:grimoji/config/powerups.dart';
import 'package:grimoji/features/level/models/powerup_handler.dart';
import 'package:grimoji/features/level/state.dart';
import 'package:grimoji/features/level/widgets/footer/powerups/comet/analyzer.dart';
import 'package:logging/logging.dart';

class CometHandler implements PowerupHandler {
  static final _log = Logger('CometHandler');

  @override
  Future<void> execute(
    BuildContext context,
    Powerup powerup,
    LevelState levelState,
  ) async {
    try {
      if (levelState.gameState.isGameOver || levelState.gameState.isPaused) {
        return;
      }

      final target = CometAnalyzer.findBestBlastCenter(
        grid: levelState.coordinator.engine.grid,
        targetEmoji: levelState.level.targetEmoji,
      );
      _log.info('Comet target: ${target.row}, ${target.col}');

      final animation = levelState.startPowerupAnimation();
      levelState.triggerComet(target);

      await animation;
      await levelState.coordinator.cometTile(target);
    } catch (e) {
      _log.info('Cancelled: $e');
      levelState.updatePowerupHoverTarget(null);
    }
  }
}
