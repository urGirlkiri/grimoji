import 'package:grimoji/game/mechanics/match3/engines/game.dart';
import 'package:grimoji/game/mechanics/match3/models/match_group.dart';
import 'package:grimoji/game/mechanics/match3/state.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';

class CascadeProcessor {
  final GameEngine engine;
  final GameState state;

  CascadeProcessor({required this.engine, required this.state});

  Future<bool> executeCascade(
    List<MatchGroup> groups,
    TileCoordinate target,
  ) async {
    final result = engine.processCascadeStep(
      matchedGroups: groups,
      targetCoordinate: target,
      isFirstMatch: false,
    );
    return result.tilesToDestroy.isNotEmpty ||
        result.transmutedTiles.isNotEmpty ||
        result.transformed.isNotEmpty ||
        result.collectedEmojis.isNotEmpty ||
        result.hasTriggeredBombs;
  }
}
