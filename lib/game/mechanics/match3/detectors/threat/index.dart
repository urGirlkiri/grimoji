import 'package:flutter/foundation.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/behavior_register.dart';
import 'package:grimoji/game/mechanics/alchemy/recipe_book.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/detectors/match.dart';
import 'package:grimoji/game/mechanics/match3/detectors/threat/isolate.dart';
import 'package:grimoji/game/mechanics/match3/detectors/threat/models/threat_scan.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';

class ThreatDetector {
  static Future<TileCoordinate?> findTarget({
    required List<List<Tile>> grid,
    required GameEmoji targetEmoji,
    Set<TileCoordinate> excluded = const {},
  }) async {
    final gridVisuals = grid
        .map((row) => row.map((tile) => tile.emoji.visual).toList())
        .toList();

    final gridBehaviors = grid
        .map((row) => row.map((tile) => tile.behavior != null).toList())
        .toList();

    final intrusiveEnemies = BehaviorRegister.intrusiveEmojis
        .map((emoji) => emoji.visual)
        .toSet();

    final solidObstacles = MatchDetector.unmatchableEmojis
        .map((emoji) => emoji.visual)
        .toSet();

    final recipeChainSteps = RecipeBook.getRecipeChainSteps(
      targetEmoji,
    ).map((emoji, step) => MapEntry(emoji.visual, step));

    final excludedPositions = excluded
        .map((coord) => '${coord.row},${coord.col}')
        .toSet();

    final targetCoordinates = await compute(
      isolate,
      ThreatScan(
        gridVisuals: gridVisuals,
        hasBehavior: gridBehaviors,
        rows: BoardManager.rows,
        cols: BoardManager.cols,
        intrusiveVisuals: intrusiveEnemies,
        unmatchableVisuals: solidObstacles,
        targetVisual: targetEmoji.visual,
        recipeChainSteps: recipeChainSteps,
        excludedPositions: excludedPositions,
      ),
    );

    if (targetCoordinates == null) return null;
    return TileCoordinate(row: targetCoordinates[0], col: targetCoordinates[1]);
  }
}
