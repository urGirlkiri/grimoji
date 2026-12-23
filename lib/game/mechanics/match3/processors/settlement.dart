import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/engines/game.dart';
import 'package:grimoji/game/mechanics/match3/models/board_region.dart';
import 'package:grimoji/game/mechanics/match3/models/match_group.dart';
import 'package:grimoji/game/mechanics/match3/state.dart';
import 'package:grimoji/game/mechanics/match3/types.dart';
import 'package:grimoji/utils/frame.dart';

class SettlementProcessor {
  final GameEngine engine;
  final GameState state;
  final BoardManager boardManager;

  SettlementProcessor({
    required this.engine,
    required this.state,
    required this.boardManager,
  });

  Future<GravityResult?> settleBoard(
    BoardRegion toDestroy, {
    bool clearFlyingFlags = false,
  }) async {
    final deltas = boardManager.applyGravity(toDestroy.coordinates);

    engine.initializeBehaviors();

    if (clearFlyingFlags) boardManager.clearAllFlyingFlags();

    state.updateUI();
    await waitForEndOfFrame(skip: state.skipVisuals);
    if (state.isDisposed) return null;

    boardManager.triggerInitialFall();

    state.updateUI();
    await waitForEndOfFrame(skip: state.skipVisuals);
    if (state.isDisposed) return null;

    if (!await _delay(fallDuration)) return null;

    return deltas;
  }

  Future<GravityResult?> afterCascade(
    BoardRegion toDestroy,
    BoardRegion toCollect,
    List<MatchGroup> matchedGroups,
  ) async {
    final BoardRegion matches = matchedGroups.combinedRegion;

    bool hasAoE = toDestroy.coordinates.any(
      (coord) => !matches.contains(coord),
    );
    bool hasTransmutations = engine.grid.any(
      (row) => row.any((t) => t.isTransmuting),
    );

    if (hasAoE || hasTransmutations) {
      await Future.delayed(matchFreezeDuration);
      boardManager.clearTransmutingFlags();
    } else {
      await Future.delayed(emptyTransmuteDelay);
    }

    final BoardRegion alltoDestroy = toDestroy.merge(toCollect);

    return await settleBoard(alltoDestroy, clearFlyingFlags: true);
  }

  Future<bool> afterDetonation(BoardRegion blasttoDestroy) async {
    if (await settleBoard(blasttoDestroy, clearFlyingFlags: true) == null) {
      return false;
    }
    engine.processPendingBlasts();
    return true;
  }

  Future<bool> _delay(Duration duration) async {
    state.updateUI();
    if (state.skipVisuals) return !state.isDisposed;
    await Future.delayed(duration);
    return !state.isDisposed;
  }
}
