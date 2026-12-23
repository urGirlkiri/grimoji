import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/testtube/models/result.dart';
import 'package:grimoji/game/mechanics/match3/detectors/match.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';

class TestTubeAnalyzer {
  static Future<AnalysisResult> analyzeTarget({
    required List<List<Tile>> grid,
    required TileCoordinate target,
  }) async {
    final rows = grid.length;
    final cols = grid[0].length;

    final availableEmojis = Emojis.all;
    AnalysisResult? bestResult;
    int bestScore = -1;

    final originalEmoji = grid[target.row][target.col].emoji;

    for (final emoji in availableEmojis) {
      if (MatchDetector.unmatchableEmojis.contains(emoji)) {
        continue;
      }

      grid[target.row][target.col].emoji = emoji;

      final allMatches = MatchDetector.findMatchedGroups(grid);

      final targetMatches = allMatches
          .where((m) => m.coordinates.contains(target))
          .toList();

      if (targetMatches.isNotEmpty) {
        int currentScore = 0;
        int maxSize = 0;
        String matchType = 'simple';

        for (final match in targetMatches) {
          final size = match.coordinates.length;

          currentScore += size * 10;

          if (size >= 5 && !match.isSpecial) {
            currentScore += 500;
            matchType = 'five_in_row';
          } else if (match.isSpecial) {
            currentScore += 300;
            matchType = 'special_shape';
          } else if (size >= 4) {
            currentScore += 100;
            matchType = '4_in_row';
          } else {
            matchType = '3_in_row';
          }

          if (size > maxSize) {
            maxSize = size;
          }
        }

        if (currentScore > bestScore) {
          bestScore = currentScore;
          bestResult = AnalysisResult(
            bestEmoji: emoji,
            matchType: matchType,
            matchSize: maxSize,
          );
        }
      }
    }

    grid[target.row][target.col].emoji = originalEmoji;

    bestResult ??= _findFallbackMatch(
      grid,
      target,
      rows,
      cols,
      availableEmojis,
    );

    bestResult ??= AnalysisResult(
      bestEmoji: availableEmojis.firstWhere(
        (e) => !MatchDetector.unmatchableEmojis.contains(e),
      ),
      matchType: 'none',
      matchSize: 0,
    );

    return bestResult;
  }

  static AnalysisResult? _findFallbackMatch(
    List<List<Tile>> grid,
    TileCoordinate target,
    int rows,
    int cols,
    List<GameEmoji> availableEmojis,
  ) {
    final left = target.col > 0 ? grid[target.row][target.col - 1].emoji : null;
    final right = target.col < cols - 1
        ? grid[target.row][target.col + 1].emoji
        : null;

    if (left != null &&
        right != null &&
        left == right &&
        !MatchDetector.unmatchableEmojis.contains(left)) {
      return AnalysisResult(bestEmoji: left, matchType: 'simple', matchSize: 3);
    }
    if (left != null && !MatchDetector.unmatchableEmojis.contains(left)) {
      return AnalysisResult(bestEmoji: left, matchType: 'simple', matchSize: 2);
    }
    if (right != null && !MatchDetector.unmatchableEmojis.contains(right)) {
      return AnalysisResult(
        bestEmoji: right,
        matchType: 'simple',
        matchSize: 2,
      );
    }

    final up = target.row > 0 ? grid[target.row - 1][target.col].emoji : null;
    final down = target.row < rows - 1
        ? grid[target.row + 1][target.col].emoji
        : null;

    if (up != null &&
        down != null &&
        up == down &&
        !MatchDetector.unmatchableEmojis.contains(up)) {
      return AnalysisResult(bestEmoji: up, matchType: 'simple', matchSize: 3);
    }
    if (up != null && !MatchDetector.unmatchableEmojis.contains(up)) {
      return AnalysisResult(bestEmoji: up, matchType: 'simple', matchSize: 2);
    }
    if (down != null && !MatchDetector.unmatchableEmojis.contains(down)) {
      return AnalysisResult(bestEmoji: down, matchType: 'simple', matchSize: 2);
    }

    return null;
  }
}
