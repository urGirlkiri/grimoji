import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/behavior_register.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/detectors/match.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';

class CometAnalyzer {
  static TileCoordinate findBestBlastCenter({
    required List<List<Tile>> grid,
    required GameEmoji targetEmoji,
    int radius = cometBlastRadius,
  }) {
    final rows = grid.length;
    final cols = grid[0].length;

    final intrusiveVisuals = BehaviorRegister.intrusiveEmojis
        .map((e) => e.visual)
        .toSet();
    final unmatchableVisuals = MatchDetector.unmatchableEmojis
        .map((e) => e.visual)
        .toSet();

    var best = TileCoordinate(row: rows ~/ 2, col: cols ~/ 2);
    var bestScore = double.negativeInfinity;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        var score = 0.0;

        for (var dr = -radius; dr <= radius; dr++) {
          for (var dc = -radius; dc <= radius; dc++) {
            final nr = r + dr;
            final nc = c + dc;
            if (nr < 0 || nr >= rows || nc < 0 || nc >= cols) {
              score -= 2; 
              continue;
            }
            final tile = grid[nr][nc];
            final emoji = tile.morphTarget ?? tile.emoji;
            if (emoji == targetEmoji) {
              score += 3;
            } else if (intrusiveVisuals.contains(emoji.visual)) {
              score += 2;
            } else if (unmatchableVisuals.contains(emoji.visual)) {
              score += 1.5;
            }
            if (tile.isCollectiblePowerup) score -= 4;
            if (_isBusy(tile)) score -= 5;
          }
        }

        score -= (r - rows / 2).abs() * 0.05 + (c - cols / 2).abs() * 0.05;

        if (score > bestScore) {
          bestScore = score;
          best = TileCoordinate(row: r, col: c);
        }
      }
    }
    return best;
  }

  static bool _isBusy(Tile tile) =>
      tile.isExploding ||
      tile.isTriggered ||
      tile.isMerging ||
      tile.isTransmuting ||
      tile.isFlying ||
      tile.isShuffling ||
      tile.isAbducted ||
      tile.isSwallowTarget ||
      tile.isLineClearTarget;
}
