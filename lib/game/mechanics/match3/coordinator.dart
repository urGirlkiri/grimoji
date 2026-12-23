import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:grimoji/config/constants.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/action_type.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior_action.dart';
import 'package:grimoji/game/mechanics/alchemy/reactions/models/reaction.dart';
import 'package:grimoji/game/mechanics/alchemy/recipe_book.dart';
import 'package:grimoji/game/audio/audio_controller.dart';
import 'package:grimoji/game/audio/sounds/sfx.dart';
import 'package:grimoji/game/mechanics/match3/announcer.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ghost_dive/effect.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam_type.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/wheel_roll/effect.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/controllers/hint.dart';
import 'package:grimoji/game/mechanics/match3/detectors/match.dart';
import 'package:grimoji/game/mechanics/match3/detectors/swipe.dart';
import 'package:grimoji/game/mechanics/match3/engines/game.dart';
import 'package:grimoji/game/mechanics/match3/models/board_region.dart';
import 'package:grimoji/game/mechanics/match3/models/collected_emoji.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/models/match_group.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';
import 'package:grimoji/game/mechanics/match3/processors/effects/index.dart';
import 'package:grimoji/game/mechanics/match3/processors/effects/models/pending_ghost_dive.dart';
import 'package:grimoji/game/mechanics/match3/processors/fever/index.dart';
import 'package:grimoji/game/mechanics/match3/processors/settlement.dart';
import 'package:grimoji/game/mechanics/match3/state.dart';
import 'package:grimoji/game/mechanics/match3/types.dart';
import 'package:grimoji/utils/frame.dart';
import 'package:logging/logging.dart';

class GameCoordinator {
  final GameEngine engine;
  final GameState state;
  final BoardManager boardManager;
  final AudioController audio;
  final BoardAnnouncer announcer;

  final void Function(int) onTargetAcquired;
  final Future<bool> Function() onComboFinished;
  final bool Function() hasMaxCStars;
  void Function(int row, int col, bool isHorizontal)? onLineClear;
  Future<void> Function(RollEffect)? onWheelRoll;
  Future<void> Function(GhostDiveEffect)? onGhostDive;
  Future<void> Function(GhostDiveEffect)? onGhostHaunt;

  void Function({
    int intrusiveDestroyed,
    int shapeMerges,
    int ghostThreats,
    int blackHoleClears,
    int barberPoleClears,
  })?
  onCrimsonProgress;
  final Logger _log = Logger('GameCoordinator');

  late final SettlementProcessor _settlement;
  late final EffectsProcessor _effects;
  late final FeverProcessor _fever;
  late final HintController _hint;

  GameCoordinator({
    required this.engine,
    required this.state,
    required this.boardManager,
    required this.audio,
    required this.announcer,
    required this.onTargetAcquired,
    required this.onComboFinished,
    required this.hasMaxCStars,
    required List<String> startingBoosters,
  }) {
    _settlement = SettlementProcessor(
      engine: engine,
      state: state,
      boardManager: boardManager,
    );

    _effects = EffectsProcessor(
      engine: engine,
      state: state,
      boardManager: boardManager,
      settlement: _settlement,
    );
    _hint = HintController(engine: engine, state: state, audio: audio);
    _fever = FeverProcessor(
      engine: engine,
      state: state,
      boardManager: boardManager,
      effects: _effects,
      hint: _hint,
      cascadeSequence: _cascadeSequence,
      processEffects: ({required isHorizontal, required isWrapping}) =>
          _processEffects(isHorizontal: isHorizontal, isWrapping: isWrapping),
      dispatchGhostEffects: (ghosts, {required simultaneous}) =>
          _dispatchGhostEffects(ghosts, simultaneous: simultaneous),
      sweepBehaviors: _drainBehaviorFlags,
      hasMaxCStars: hasMaxCStars,
    );
    state.setHintsEnabled(startingBoosters.contains('crystal_ball'));
  }

  void initialize() {
    engine.initialize();
    _hint.reset();
  }

  void startInitialDrop() {
    boardManager.triggerInitialFall();
    state.updateUI();
    _hint.reset();
  }

  Future<void> resolveTap(TileCoordinate coord) async {
    if (state.isGameOver || state.isPaused) return;

    final tile = engine.grid[coord.row][coord.col];

    final reaction = RecipeBook.getReactionFor(tile.emoji);
    final isExplosive =
        reaction != null && reaction.type == ReactionType.explosive;

    if (isExplosive && !tile.isTriggered) {
      state.setProcessing(true);
      _hint.clear();
      audio.playSfx(Sfx.trigger);
      tile.isTriggered = true;
      state.updateUI();
      await _cascadeSequence(coord);
      return;
    }

    final actions = engine.processTappedBehavior(tile, coord.row, coord.col);

    if (actions.isEmpty) return;

    state.setProcessing(true);
    _hint.clear();

    if (!actions.any((a) => a.type == ActionType.ghostDive)) {
      audio.playSfx(Sfx.swipe);
    }

    engine.executeBehaviorActions(actions, coord.row, coord.col);
    state.updateUI();

    if (_effects.hasSwallowPending) {
      audio.playSfx(Sfx.glug);
      if (!await _safeDelay(swallowAnimationLock)) return;
    }

    if (!await _processEffects(isHorizontal: true, isWrapping: true)) {
      return;
    }

    await _drainBehaviorFlags();
    if (state.isDisposed) return;

    await _cascadeSequence(coord);
  }

  Future<void> resolveSwipe(
    TileCoordinate dCoord,
    TileCoordinate tCoord,
  ) async {
    final dtile = engine.grid[dCoord.row][dCoord.col];

    if (state.isGameOver || state.isPaused) return;

    state.setProcessing(true);
    _hint.clear();

    final decision = engine.evaluateSwipe(dCoord, tCoord);

    if (decision.type == SwipeResult.invalid) {
      audio.playSfx(Sfx.invalidMove);
      boardManager.swapTiles(dCoord, tCoord);
      state.updateUI();

      if (!await _safeDelay(swapSpeed)) return;

      boardManager.swapTiles(tCoord, dCoord);
      state.updateUI();

      state.setHasTargetCombo(false);
      state.setProcessing(false);
      _hint.reset();
      return;
    }

    audio.playSfx(Sfx.swipe);

    final isAnyGhostDive = decision.actions.any(
      (action) => action.type == ActionType.ghostDive,
    );
    state.updateUI();
    if (!isAnyGhostDive && !await _safeDelay(postSwipeScanDelay)) return;

    if (decision.type == SwipeResult.specialBehavior) {
      final TileCoordinate triggerCoord = dtile.behavior != null
          ? tCoord
          : dCoord;

      final bool isHorizontal = dCoord.row == tCoord.row;
      final bool isPositive = isHorizontal
          ? tCoord.col > dCoord.col
          : tCoord.row > dCoord.row;

      engine.executeBehaviorActions(
        decision.actions,
        triggerCoord.row,
        triggerCoord.col,
      );
      state.updateUI();

      final hasSwallow = _effects.hasSwallowPending;
      if (hasSwallow) {
        audio.playSfx(Sfx.glug);
        if (!await _safeDelay(swallowAnimationLock)) return;
      }

      if (!await _processEffects(
        isHorizontal: isHorizontal,
        isWrapping: isPositive,
      )) {
        return;
      }

      await _drainBehaviorFlags();
      if (state.isDisposed) return;

      await _cascadeSequence(tCoord);
      return;
    }

    await _cascadeSequence(tCoord);
  }

  Future<void> shuffleBoard() async {
    state.setShuffleProgress(0.0);
    state.setShuffling(true);

    if (!await _safeDelay(shuffleWipeHalfTime)) return;

    engine.shuffleGrid();

    state.setShuffleProgress(1.0);
    state.updateUI();

    if (!await _safeDelay(shuffleWipeHalfTime)) return;

    state.setShuffling(false);

    if (!state.isFeverTime) {
      _hint.reset();
    }
  }

  void togglePause() {
    state.setPaused(!state.isPaused);
  }

  Future<void> executeFeverSequence(
    int bonusBombs,
    VoidCallback onSpawn,
  ) async {
    final completed = await _fever.executeSequence(
      bonusBombs: bonusBombs,
      onSpawn: onSpawn,
    );
    if (!completed || state.isDisposed) return;

    state.setGameOver();
    while ((state.isProcessing || announcer.isSpeaking || state.isShuffling) &&
        !state.isDisposed) {
      await Future<void>.delayed(flagPollingInterval);
    }
    if (state.isDisposed) return;

    await Future<void>.delayed(postFeverResultsDelay);
  }

  void skipFever() {
    state.setGameOver();
    state.skipVisuals = true;
    audio.suppressSfx = true;
    _fever.skip();
  }

  void dispose() {
    _hint.dispose();
    state.dispose();
  }

  void resetHintTimer() => _hint.reset();
  void clearHint() => _hint.clear();
  void cancelHintTimer() => _hint.cancel();

  Future<void> punchImpact(TileCoordinate coord) async {
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed) return;

    final tile = engine.grid[coord.row][coord.col];
    tile.isExploding = true;
    state.updateUI();
    audio.playSfx(Sfx.explode);
  }

  Future<void> punchTile(TileCoordinate coord) async {
    if (state.isGameOver || state.isDisposed || state.isProcessing) return;
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed || state.isProcessing) return;

    state.setProcessing(true);
    final tile = engine.grid[coord.row][coord.col];
    tile.isExploding = true;
    state.updateUI();
    if (tile.emoji == engine.level.targetEmoji) {
      _resolveCollectedEmojis([CollectedEmoji(emoji: tile.emoji, count: 1)]);
    }

    await _safeDelay(matchFreezeDuration);
    if (state.isDisposed) return;

    await _settlement.settleBoard(BoardRegion({coord}));
    await _finalizeTurnLifecycle();
  }

  Future<void> bloodDropImpact(TileCoordinate coord) async {
    if (state.isGameOver || state.isDisposed) return;
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed) return;

    final tile = engine.grid[coord.row][coord.col];
    tile
      ..emoji = Emojis.barberPole
      ..reset()
      ..clearBehavior()
      ..isPowerupTarget = false
      ..isBloodTarget = true;
    engine.initializeBehaviors();
    audio.playSfx(Sfx.bloodSplatter);
    state.updateUI();
  }

  Future<void> bloodTile(TileCoordinate coord) async {
    if (state.isGameOver || state.isDisposed || state.isProcessing) return;
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed || state.isProcessing) return;

    state.setProcessing(true);

    final actions = [
      const BehaviorAction(type: ActionType.clearRow),
      const BehaviorAction(type: ActionType.clearCol),
    ];
    engine.executeBehaviorActions(actions, coord.row, coord.col);
    audio.playSfx(Sfx.mediumWhoosh);
    state.updateUI();

    await _drainBehaviorFlags(false);
    if (state.isDisposed) return;

    await _cascadeSequence(coord);
  }

  TileSet _cometBlastArea(TileCoordinate center) {
    final tiles = <TileCoordinate>{};
    for (var dr = -cometBlastRadius; dr <= cometBlastRadius; dr++) {
      for (var dc = -cometBlastRadius; dc <= cometBlastRadius; dc++) {
        final r = center.row + dr;
        final c = center.col + dc;
        if (r >= 0 &&
            r < BoardManager.rows &&
            c >= 0 &&
            c < BoardManager.cols) {
          tiles.add(TileCoordinate(row: r, col: c));
        }
      }
    }
    return tiles;
  }

  Future<void> cometImpact(TileCoordinate center) async {
    if (state.isGameOver || state.isDisposed) return;
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed) return;

    for (final coord in _cometBlastArea(center)) {
      engine.grid[coord.row][coord.col].cometConsumed = true;
    }
    engine.grid[center.row][center.col].isPowerupTarget = false;
    state.updateUI();
  }

  Future<void> cometTile(TileCoordinate center) async {
    if (state.isGameOver || state.isDisposed) return;
    await _waitIfPaused();
    while (state.isProcessing && !state.isGameOver && !state.isDisposed) {
      await Future<void>.delayed(flagPollingInterval);
    }
    if (state.isGameOver || state.isDisposed) return;

    state.setProcessing(true);

    final blast = _cometBlastArea(center);

    engine.grid[center.row][center.col].isPowerupTarget = false;
    state.updateUI();
    final collected = <CollectedEmoji>[];

    for (final coord in blast) {
      final tile = engine.grid[coord.row][coord.col];
      if (tile.emoji == engine.level.targetEmoji) {
        collected.add(CollectedEmoji(emoji: tile.emoji, count: 1));
      }
    }

    if (collected.isNotEmpty) _resolveCollectedEmojis(collected);

    await _safeDelay(matchFreezeDuration);
    if (state.isDisposed) return;

    await _settlement.settleBoard(BoardRegion(blast));
    await _cascadeSequence(center);
  }

  Future<void> testTubeImpact(
    TileCoordinate coord,
    GameEmoji targetEmoji,
  ) async {
    if (state.isGameOver || state.isDisposed) return;
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed) return;

    state.setProcessing(true);

    final tile = engine.grid[coord.row][coord.col];
    tile
      ..emoji = targetEmoji
      ..reset()
      ..clearBehavior()
      ..isPowerupTarget = false
      ..isTestTubeTarget = true;
    engine.initializeBehaviors();
    audio.playSfx(Sfx.potionDrop);
    state.updateUI();

    await Future.delayed(greenDropDuration);

    if (state.isDisposed || state.isGameOver) return;

    tile.isTestTubeTarget = false;
    state.updateUI();

    await _cascadeSequence(coord);
  }

  final List<(int, TileCoordinate, UFOBeamType)> _pendingBeamImpacts = [];
  bool _isDrainingBeamImpacts = false;

  Future<void> ufoBeamImpact(
    int beamIndex,
    TileCoordinate coord,
    UFOBeamType beamType,
  ) async {
    await _waitIfPaused();
    if (state.isGameOver || state.isDisposed) return;

    if (beamType == UFOBeamType.abduct) {
      engine.grid[coord.row][coord.col].isAbducted = true;
      state.updateUI();
    } else {
      engine.grid[coord.row][coord.col].isExploding = true;
      state.updateUI();
    }

    _pendingBeamImpacts.add((beamIndex, coord, beamType));
    _drainBeamImpacts();
  }

  Future<void> _drainBeamImpacts() async {
    if (_isDrainingBeamImpacts || _pendingBeamImpacts.isEmpty) return;
    if (state.isProcessing || state.isPaused || state.isDisposed) {
      if (!state.isDisposed && !state.isGameOver) {
        Future.delayed(const Duration(milliseconds: 100), _drainBeamImpacts);
      }
      return;
    }

    _isDrainingBeamImpacts = true;
    while (_pendingBeamImpacts.isNotEmpty &&
        !state.isDisposed &&
        !state.isGameOver) {
      final impact = _pendingBeamImpacts.removeAt(0);
      await _runBeamImpact(impact.$1, impact.$2, impact.$3);
    }
    _isDrainingBeamImpacts = false;
  }

  Future<void> _runBeamImpact(
    int beamIndex,
    TileCoordinate coord,
    UFOBeamType beamType,
  ) async {
    state.setProcessing(true);

    if (beamType == UFOBeamType.abduct) {
      if (await _settlement.settleBoard(BoardRegion({coord})) == null) return;
      await _cascadeSequence(coord);
      return;
    }

    engine.grid[coord.row][coord.col].isExploding = true;
    state.updateUI();

    await Future.delayed(matchFreezeDuration);
    if (state.isDisposed) return;

    if (await _settlement.settleBoard(BoardRegion({coord})) == null) return;

    await _cascadeSequence(coord);
  }

  Future<void> _cascadeSequence(TileCoordinate focusCoordinate) async {
    await _runCoreCascadeLoop(focusCoordinate);
    await _finalizeTurnLifecycle();
  }

  Future<bool> _executeCascadePhase(TileCoordinate targetCoordinate) async {
    bool isFirstMatch = true;
    bool executionOccurred = false;
    Set<int> affectedColumns = {};
    Set<int> affectedRows = {};
    bool hadLegendaryEmo = false;

    while (true) {
      await _waitIfPaused();
      if (state.isDisposed) return false;

      final matchedGroups = (affectedColumns.isEmpty || affectedRows.isEmpty)
          ? MatchDetector.findMatchedGroups(boardManager.gridTiles)
          : MatchDetector.findMatchesInVectors(
              grid: boardManager.gridTiles,
              affectedColumns: affectedColumns,
              affectedRows: affectedRows,
            );

      final removed = <MatchGroup>[];
      matchedGroups.removeWhere((group) {
        final blocked = group.coordinates.any((c) {
          final tile = engine.grid[c.row][c.col];
          return tile.isTriggered || tile.isExploding || tile.isMerging;
        });
        if (blocked) removed.add(group);
        return blocked;
      });
      if (removed.isNotEmpty) {
        _log.warning(
          'Removed ${removed.length} groups due to dirty flags: ${removed.map((g) => '${g.emoji.visual}:${g.coordinates.length}').join(', ')}',
        );
      }

      if (matchedGroups.isEmpty) break;

      executionOccurred = true;

      if (!isFirstMatch) {
        state.incrementCombo();
        final rate = (1.0 + state.currentComboMultiplier * 0.1).clamp(1.0, 1.5);
        audio.playSfx(Sfx.comboChime, playbackRate: rate);
      }

      if (!await _handleMatchAnimations(
        matchedGroups,
        isFirstMatch,
        targetCoordinate,
      )) {
        return false;
      }

      final stepResult = engine.processCascadeStep(
        matchedGroups: matchedGroups,
        targetCoordinate: targetCoordinate,
        isFirstMatch: isFirstMatch,
        isFeverTime: state.isFeverTime,
      );

      final shapeMerges = matchedGroups.where((g) => g.isSpecial).length;
      final intrusiveCount = _countIntrusive(stepResult.tilesToDestroy);
      onCrimsonProgress?.call(
        shapeMerges: shapeMerges,
        intrusiveDestroyed: intrusiveCount,
      );

      final mergedFlyingTargets = await _handleFlyingTargets(
        stepResult.collectedEmojis,
        stepResult.tilesToDestroy,
      );
      if (state.isDisposed) return false;

      final tilesCleared =
          stepResult.tilesToDestroy.length + mergedFlyingTargets.length;
      state.addClearedTiles(tilesCleared);

      onCrimsonProgress?.call(
        intrusiveDestroyed: _countIntrusive(stepResult.tilesToDestroy),
      );

      for (var coord in stepResult.transformed) {
        final tile = engine.grid[coord.row][coord.col];
        if (RecipeBook.isLegendary(tile.emoji)) {
          hadLegendaryEmo = true;
        }
      }

      final gravityDeltas = await _settlement.afterCascade(
        BoardRegion(stepResult.tilesToDestroy),
        BoardRegion(mergedFlyingTargets),
        matchedGroups,
      );
      if (gravityDeltas == null) return false;
      affectedColumns = gravityDeltas.cols;
      affectedRows = gravityDeltas.rows;

      isFirstMatch = false;
    }

    if (hadLegendaryEmo) {
      state.setLegendaryEmoji(true);
    }

    return executionOccurred;
  }

  Future<bool> _executeDetonatorPhase() async {
    bool executionOccurred = false;

    while (true) {
      List<Tile> primedBombs = boardManager.getTriggeredEmojis();
      if (primedBombs.isEmpty) break;

      executionOccurred = true;
      await _waitIfPaused();
      if (state.isDisposed) return false;

      final stepResult = engine.processDetonationStep();
      _resolveCollectedEmojis(stepResult.collectedEmojis);

      final targetFlyingTransforms = _handleTargetFlyingTransforms(
        stepResult.transformed,
      );

      boardManager.flagFlyingTargetEmojis(stepResult.destroyed);
      state.updateUI();

      await Future.delayed(matchFreezeDuration);
      if (state.isDisposed) return false;

      final TileSet blastDestroyed = {
        ...stepResult.destroyed,
        ...targetFlyingTransforms,
      };

      onCrimsonProgress?.call(
        intrusiveDestroyed: _countIntrusive(blastDestroyed),
      );

      if (!await _settlement.afterDetonation(BoardRegion(blastDestroyed))) {
        return false;
      }

      if (await _handleDetonationBehaviorDrain()) {
        continue;
      }
    }

    return executionOccurred;
  }

  Future<void> _finalizeTurnLifecycle() async {
    if (state.isDisposed) return;
    if (!engine.hasPossibleMoves() && !state.isGameOver && !state.isFeverTime) {
      await shuffleBoard();
    }

    _effects.clearWheelTriggers();

    await engine.processTurnEndBehaviors();
    state.updateUI();

    if (boardManager.hasClownShuffling()) {
      audio.playSfx(Sfx.clownLaugh);
      if (!await _safeDelay(clownShuffleDuration)) return;
    }
    boardManager.clearShufflingFlags();

    await _processClownMatches();
    if (state.isDisposed) return;

    if (!await _safeDelay(turnEndInputUnlockDelay)) return;

    state.setHasTargetCombo(false);
    state.setProcessing(false);

    if (!state.isDisposed) {
      state.updateUI();
      _hint.reset();
      await onComboFinished();
    }
  }

  Future<void> _processClownMatches() async {
    await _runCoreCascadeLoop(TileCoordinate(row: 3, col: 2));
  }

  Future<void> _runCoreCascadeLoop(TileCoordinate focusCoordinate) async {
    if (state.isDisposed) return;
    if (!_isDrainingBeamImpacts) announcer.clear();
    state.setComboMultiplier(0);
    state.resetTilesCleared();

    final Set<TurnEvent> events = {};

    while (true) {
      bool cascadeOccurred = await _executeCascadePhase(focusCoordinate);
      if (state.isDisposed) return;

      bool detonationOccurred = await _executeDetonatorPhase();
      if (state.isDisposed) return;

      _recordTurnEvents(
        events: events,
        cascadeOccurred: cascadeOccurred,
        detonationOccurred: detonationOccurred,
      );

      if (!await _processEffects(isHorizontal: true, isWrapping: true)) {
        return;
      }

      if (!cascadeOccurred && !detonationOccurred) {
        break;
      }
    }

    announcer.evaluateTurn(
      events: events,
      combo: state.currentComboMultiplier,
      tilesCleared: state.tilesCleared,
    );

    if (announcer.isSpeaking) {
      announcer.startCooldown();
    }
  }

  void _resolveCollectedEmojis(List<CollectedEmoji> collections) {
    for (var collection in collections) {
      if (collection.emoji == engine.level.targetEmoji) {
        state.setHasTargetCombo(true);
        onTargetAcquired(collection.count);
      }
    }
    state.updateUI();
  }

  Future<void> _waitIfPaused() async {
    while (state.isPaused && !state.isDisposed) {
      await Future.delayed(postSwipeScanDelay);
    }
  }

  void _forEachTile(void Function(int row, int col, Tile tile) action) {
    for (int r = 0; r < BoardManager.rows; r++) {
      for (int c = 0; c < BoardManager.cols; c++) {
        action(r, c, engine.grid[r][c]);
      }
    }
  }

  int _countIntrusive(Iterable<TileCoordinate> coords) {
    if (intrusiveEmojis.isEmpty) return 0;
    int count = 0;
    for (final coord in coords) {
      if (intrusiveEmojis.contains(engine.grid[coord.row][coord.col].emoji)) {
        count++;
      }
    }
    return count;
  }

  Future<bool> _safeDelay(Duration duration) async {
    if (state.skipVisuals) return !state.isDisposed;
    await Future.delayed(duration);
    return !state.isDisposed;
  }

  Future<bool> _refreshAndWait(Duration duration) async {
    state.updateUI();
    await waitForEndOfFrame(skip: state.skipVisuals);
    if (state.isDisposed) return false;
    if (state.skipVisuals) return true;
    await Future.delayed(duration);
    return !state.isDisposed;
  }

  TileSet _collectFlyingTargets({TileSet? excluding}) {
    final result = <TileCoordinate>{};

    _forEachTile((r, c, tile) {
      if (!tile.isFlying && !tile.isCollectiblePowerup) return;

      if (excluding?.contains(TileCoordinate(row: r, col: c)) ?? false) {
        return;
      }

      result.add(TileCoordinate(row: r, col: c));
    });

    return result;
  }

  Future<bool> _handleDetonationBehaviorDrain() async {
    return await _drainBehaviorFlags();
  }

  TileSet _handleTargetFlyingTransforms(TileSet transformed) {
    final targetFlyingTransforms = <TileCoordinate>{};
    for (var coord in transformed) {
      final tile = engine.grid[coord.row][coord.col];
      _resolveCollectedEmojis([CollectedEmoji(emoji: tile.emoji, count: 1)]);
      if (tile.emoji == engine.level.targetEmoji) {
        tile.isFlying = true;
        targetFlyingTransforms.add(coord);
      }
    }
    return targetFlyingTransforms;
  }

  Future<TileSet> _handleFlyingTargets(
    List<CollectedEmoji> collectedEmojis,
    TileSet tilesToDestroy,
  ) async {
    _resolveCollectedEmojis(collectedEmojis);
    boardManager.flagFlyingTargetEmojis(tilesToDestroy);
    await _drainBehaviorFlags();
    final mergedFlyingTargets = _collectFlyingTargets(
      excluding: tilesToDestroy,
    );
    state.updateUI();
    return mergedFlyingTargets;
  }

  Future<bool> _handleMatchAnimations(
    List<MatchGroup> matchedGroups,
    bool isFirstMatch,
    TileCoordinate targetCoordinate,
  ) async {
    engine.categorizeAnimations(matchedGroups, isFirstMatch, targetCoordinate);
    return await _refreshAndWait(matchFreezeDuration);
  }

  void _recordTurnEvents({
    required Set<TurnEvent> events,
    required bool cascadeOccurred,
    required bool detonationOccurred,
  }) {
    if (cascadeOccurred) {
      events.add(TurnEvent.merge);
    }

    if (detonationOccurred) {
      events.add(TurnEvent.explosion);
    }

    if (state.hasLegendaryEmoji) {
      events.add(TurnEvent.legendaryEmoji);
      state.setLegendaryEmoji(false);
    }
  }

  Future<bool> _processEffects({
    required bool isHorizontal,
    required bool isWrapping,
  }) async {
    if (_effects.hasWheelPending) {
      final wheels = _effects.prepareWheelEffects(
        isHorizontal: isHorizontal,
        isWrapping: isWrapping,
      );
      state.updateUI();
      if (!await _safeDelay(wheelWindUpDuration)) return false;
      audio.playSfxLoop(Sfx.wheelRoll);
      try {
        for (final wheel in wheels) {
          if (!state.skipVisuals) onWheelRoll?.call(wheel.effect);
        }
        for (var step = 0; step < 3; step++) {
          if (!await _safeDelay(wheelBombDropInterval)) return false;
          _effects.dropWheelBombs(wheels, step);
          state.updateUI();
        }
        if (!await _safeDelay(wheelPostDropPause)) return false;
      } finally {
        audio.stopSfxLoop(Sfx.wheelRoll);
      }
      if (!await _effects.completeWheelEffects(wheels)) return false;
    }

    if (_effects.hasGhostPending &&
        !await _dispatchGhostEffects(
          await _effects.prepareGhostEffects(),
          simultaneous: true,
        )) {
      return false;
    }

    return true;
  }

  Future<bool> _dispatchGhostEffects(
    List<PendingGhostDive> ghosts, {
    bool simultaneous = false,
  }) async {
    if (ghosts.isEmpty) return true;
    final animations = <Future<void>?>[];
    final playedSfx = <Sfx>{};
    for (final ghost in ghosts) {
      if (!state.skipVisuals) {
        final sfx = ghost.effect.isHaunting ? Sfx.ghostHaunt : Sfx.ghostDive;
        if (!simultaneous || playedSfx.add(sfx)) audio.playSfx(sfx);
        animations.add(
          ghost.effect.isHaunting
              ? onGhostHaunt?.call(ghost.effect)
              : onGhostDive?.call(ghost.effect),
        );
      }
      if (!simultaneous) {
        state.updateUI();
        if (!await _safeDelay(
          ghost.effect.isHaunting ? ghostHauntDuration : ghostDiveDuration,
        )) {
          return false;
        }
        await animations.last;
        if (state.isDisposed) return false;
      }
    }

    if (simultaneous) {
      state.updateUI();
      if (state.skipVisuals) {
        for (final animation in animations) {
          if (animation != null) unawaited(animation);
        }
      } else {
        final longest = ghosts.any((g) => g.effect.isHaunting)
            ? ghostHauntDuration
            : ghostDiveDuration;
        if (!await _safeDelay(longest)) return false;
        for (final animation in animations) {
          await animation;
          if (state.isDisposed) return false;
        }
      }
    }

    final dives = ghosts.where((g) => !g.effect.isHaunting).toList();
    _resolveCollectedEmojis(await _effects.completeGhostEffects(ghosts));
    if (dives.isNotEmpty) {
      onCrimsonProgress?.call(ghostThreats: dives.length);
    }
    return !state.isDisposed;
  }

  Future<bool> _drainBehaviorFlags([bool playLineClearWhoosh = true]) async {
    final drained = await _effects.drainBehaviorFlags();
    if (state.isDisposed) return false;

    if (drained.consumedTiles.isNotEmpty) {
      announcer.evaluateTurn(
        events: {TurnEvent.blackHole},
        combo: state.currentComboMultiplier,
        tilesCleared: drained.consumedTiles.length,
      );
    }

    if (drained.clearedLines.isNotEmpty) {
      if (!await _refreshAndWait(lineClearBeamDuration)) return false;
      if (playLineClearWhoosh) {
        switch (drained.lineClearEvents.length) {
          case 1:
            audio.playSfx(Sfx.liteWhoosh);
          case 2:
            audio.playSfx(Sfx.mediumWhoosh);
          default:
            audio.playSfx(Sfx.strongWhoosh);
        }
      }
      for (final event in drained.lineClearEvents) {
        onLineClear?.call(event.row, event.col, event.isHorizontal);
      }
      await waitForEndOfFrame();
      if (state.isDisposed) return false;
      await Future.delayed(preShatterDelay);
      if (state.isDisposed ||
          !await _effects.completeLineClear(drained.clearedLines)) {
        return false;
      }
    }
    if (drained.consumedTiles.isNotEmpty || drained.clearedLines.isNotEmpty) {
      final totalCleared =
          drained.consumedTiles.length + drained.clearedLines.length;
      state.addClearedTiles(totalCleared);
      onCrimsonProgress?.call(
        blackHoleClears: drained.consumedTiles.isNotEmpty ? 1 : 0,
        barberPoleClears: drained.clearedLines.isNotEmpty ? 1 : 0,
      );
    }
    return drained.hasBoardChanged;
  }
}
