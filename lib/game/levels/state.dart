import 'dart:async';

import 'package:grimoji/config/constants.dart';
import 'package:grimoji/config/powerups.dart';
import 'package:grimoji/game/mechanics/match3/announcer.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam_type.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/coordinator.dart';
import 'package:grimoji/game/mechanics/match3/engines/game.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/state.dart';
import 'package:grimoji/game/audio/audio_controller.dart';
import 'package:grimoji/game/audio/sounds/sfx.dart';
import 'package:grimoji/game/levels/models/game_level.dart';
import 'package:grimoji/game/levels/managers/crimson.dart';
import 'package:grimoji/game/levels/managers/goal.dart';
import 'package:grimoji/game/levels/managers/time.dart';
import 'package:grimoji/game/lifecycle.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

class LevelState extends ChangeNotifier {
  static final _log = Logger('LevelState');
  final void Function(int stars) onWin;
  final VoidCallback onLose;
  final GameLevel level;
  final AudioController audio;
  final AppLifecycleStateNotifier lifecycleNotifier;
  final List<String> startingBoosters;
  final bool isTrailer;

  final GlobalKey targetIconKey = GlobalKey();
  final GlobalKey powerupIconKey = GlobalKey();
  final Map<String, GlobalKey> powerupBtnKeys = {};
  final Map<String, ValueNotifier<int>> _powerupTokens = {};
  Offset? _powerupIconPosition;

  ValueNotifier<int> bumpPowerupToken(String powerupId) {
    return _powerupTokens.putIfAbsent(powerupId, () => ValueNotifier(0));
  }

  void bumpPowerupIcon(String powerupId) {
    bumpPowerupToken(powerupId).value++;
  }

  Offset? get powerupIconPosition => _powerupIconPosition;

  late final TimeManager timeManager;
  late final GoalManager goalManager;
  late final CrimsonFever _crimsonTracker;
  static const int bonusTime = 5;

  late final BoardManager boardManager;
  late final GameEngine engine;
  late final GameState gameState;
  late final BoardAnnouncer announcer;
  late final GameCoordinator coordinator;

  bool _isDisposed = false;
  bool _hasStarted = false;

  bool get skipVisuals => gameState.skipVisuals;
  set skipVisuals(bool value) => gameState.skipVisuals = value;

  Completer<TileCoordinate>? _powerupSelectionCompleter;
  TileCoordinate? _powerupHoverTarget;
  Powerup? _selectedPowerup;
  int _powerupHoverToken = 0;
  bool _isPowerupAnimating = false;
  TileCoordinate? _powerupTarget;
  Completer<void>? _powerupAnimationCompleter;

  void Function()? onPowerupImpact;
  void Function(String powerupId)? onPowerupCollected;

  void Function(TileCoordinate)? onBloodDrop;
  void Function(TileCoordinate)? onTestTube;

  void Function(TileCoordinate)? onComet;
  void Function(TileCoordinate)? onCometImpact;

  void Function()? onUFO;
  void Function(int beamIndex, TileCoordinate coord, UFOBeamType beamType)?
  onUFOBeamImpact;

  int get powerupHoverToken => _powerupHoverToken;

  bool get isPowerupAnimating => _isPowerupAnimating;
  TileCoordinate? get powerupTarget => _powerupTarget;

  LevelState({
    required this.onWin,
    required this.onLose,
    required this.level,
    required this.audio,
    required this.lifecycleNotifier,
    this.startingBoosters = const [],
    this.isTrailer = false,
  }) {
    goalManager = GoalManager(targetAmount: level.targetAmount);
    _crimsonTracker = CrimsonFever(level: level, goalManager: goalManager);
    timeManager = TimeManager(
      timeLimit: isTrailer ? trailerSeconds : level.timeLimit,
      onTick: notifyListeners,
      onTimeUp: _handleTimeUp,
    );

    boardManager = BoardManager(level, playSfx: audio.playSfx);
    engine = GameEngine(
      level: level,
      boardManager: boardManager,
      playSfx: audio.playSfx,
    );
    engine.initialize();
    if (startingBoosters.isNotEmpty) {
      boardManager.placeStartingBoosters(startingBoosters);
      engine.initializeBehaviors();
    }

    gameState = GameState();
    announcer = BoardAnnouncer(audio);

    coordinator = GameCoordinator(
      engine: engine,
      state: gameState,
      boardManager: boardManager,
      audio: audio,
      announcer: announcer,
      onTargetAcquired: _incrementCollectedAmnt,
      onComboFinished: () async => false,
      hasMaxCStars: () => _crimsonTracker.hasMaxStars,
      startingBoosters: startingBoosters,
    );

    onCometImpact = (coord) {
      coordinator.cometImpact(coord);
    };

    onUFOBeamImpact = (beamIndex, coord, beamType) {
      coordinator.ufoBeamImpact(beamIndex, coord, beamType);
    };

    gameState.onTilesCleared = (count) =>
        recordCrimsonProgress(tileClears: count);
    coordinator.onCrimsonProgress =
        ({
          int intrusiveDestroyed = 0,
          int shapeMerges = 0,
          int ghostThreats = 0,
          int blackHoleClears = 0,
          int barberPoleClears = 0,
        }) => recordCrimsonProgress(
          intrusiveDestroyed: intrusiveDestroyed,
          shapeMerges: shapeMerges,
          ghostThreats: ghostThreats,
          blackHoleClears: blackHoleClears,
          barberPoleClears: barberPoleClears,
        );

    gameState.addListener(notifyListeners);
    gameState.addListener(_onGameStateChanged);
    lifecycleNotifier.addListener(_onLifecycleChanged);
  }

  Timer? _lifecycleDebounce;

  void _onLifecycleChanged() {
    final state = lifecycleNotifier.value;
    _lifecycleDebounce?.cancel();

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _lifecycleDebounce = Timer(const Duration(milliseconds: 500), () {
        if (!gameState.isPaused && !gameState.isGameOver) {
          coordinator.togglePause();
        }
      });
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (gameState.isPaused && !gameState.isGameOver) {
        boardManager.settleTileCoordinates();
        coordinator.togglePause();
        gameState.updateUI();
      }
    }
  }

  void _onGameStateChanged() {
    if (gameState.isPaused || gameState.isProcessing || gameState.isGameOver) {
      timeManager.pause();
    } else {
      timeManager.resume();
    }
  }

  void _incrementCollectedAmnt(int count) async {
    if (goalManager.isComplete) {
      recordCrimsonProgress(extraTargets: count);
      return;
    }

    final previous = goalManager.collectedAmount;
    goalManager.add(count);
    notifyListeners();

    if (goalManager.isComplete) {
      final extra = (previous + count) - level.targetAmount;
      if (extra > 0) recordCrimsonProgress(extraTargets: extra);

      if (!gameState.isFeverTime) {
        timeManager.stop();
      }
    }
  }

  Future<void> startFeverSequence() async {
    if (_isDisposed || gameState.isGameOver || gameState.isFeverTime) return;

    while (gameState.isProcessing ||
        gameState.isShuffling ||
        gameState.isCollectingPowerup ||
        isPowerupAnimating ||
        announcer.isSpeaking) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    int bonusBombs = (timeManager.secondsRemaining / bonusTime).floor();
    if (isTrailer) {
      bonusBombs = bonusBombs.clamp(0, 10);
    }

    coordinator
        .executeFeverSequence(bonusBombs, () {
          timeManager.removeTime(bonusTime);
        })
        .then((_) {
          if (_isDisposed || gameState.isGameOver) return;

          audio.playMenuMusic();
          gameState.setHasTargetCombo(true);
          onWin.call(goalManager.calculateStars());
        });
  }

  Future<void> skipFeverAndComplete() async {
    if (_isDisposed) return;
    coordinator.skipFever();
    audio.playMenuMusic();
    gameState.setHasTargetCombo(true);
    while (gameState.isFeverTime && !_isDisposed) {
      await Future.delayed(const Duration(milliseconds: 50));
    }
    audio.suppressSfx = false;
    if (_isDisposed) return;
    onWin.call(goalManager.calculateStars());
  }

  void _handleTimeUp() async {
    if (gameState.isFeverTime || goalManager.isComplete) return;

    gameState.setGameOver();
    coordinator.cancelHintTimer();
    notifyListeners();

    while (gameState.isProcessing ||
        announcer.isSpeaking ||
        gameState.isShuffling) {
      await Future.delayed(const Duration(milliseconds: 250));
    }
    await Future.delayed(const Duration(milliseconds: 500));

    if (_isDisposed) return;

    coordinator.clearHint();
    audio.playMenuMusic();

    final normalStars = goalManager.calculateStars();
    if (normalStars >= 1) {
      onWin.call(normalStars);
    } else {
      onLose.call();
    }
  }

  bool get isPowerupSelecting => _powerupSelectionCompleter != null;
  Powerup? get selectedPowerup => _selectedPowerup;

  Future<TileCoordinate> awaitPowerupTile(Powerup powerup) {
    _log.fine('Starting tile selection for powerup=${powerup.id}');
    _selectedPowerup = powerup;
    _powerupSelectionCompleter = Completer<TileCoordinate>();
    coordinator.clearHint();
    notifyListeners();
    return _powerupSelectionCompleter!.future;
  }

  void onPowerTileTapped(TileCoordinate coord) {
    final completer = _powerupSelectionCompleter;
    _log.fine(
      'Tile selection received: row=${coord.row}, col=${coord.col}, '
      'hasCompleter=${completer != null}, completed=${completer?.isCompleted}',
    );
    if (completer == null || completer.isCompleted) {
      _log.warning('Ignoring powerup tile tap without an active selection');
      return;
    }
    _capturePowerupPosition();
    _powerupTarget = coord;
    boardManager.gridTiles[coord.row][coord.col].isPowerupTarget = true;
    completer.complete(coord);
    _powerupSelectionCompleter = null;
    notifyListeners();
  }

  void _capturePowerupPosition() {
    final renderBox =
        powerupIconKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final position = renderBox.localToGlobal(Offset.zero);
      _powerupIconPosition =
          position +
          Offset(renderBox.size.width / 2, renderBox.size.height / 2);
      _log.fine('Captured powerup icon position: $_powerupIconPosition');
    } else {
      _powerupIconPosition = null;
    }
  }

  Future<void> startPowerupAnimation() {
    _isPowerupAnimating = true;
    _powerupAnimationCompleter = Completer<void>();
    notifyListeners();
    return _powerupAnimationCompleter!.future;
  }

  void markPowerupImpact() {
    final target = _powerupTarget;
    if (target != null) {
      if (onPowerupImpact != null) {
        onPowerupImpact!();
      } else {
        boardManager.gridTiles[target.row][target.col].isExploding = true;
        gameState.updateUI();
        notifyListeners();
      }
    }
  }

  void triggerBloodDrop(TileCoordinate coord) {
    onBloodDrop?.call(coord);
  }

  void triggerTestTube(TileCoordinate coord) {
    onTestTube?.call(coord);
  }

  void triggerUFO() {
    audio.playSfx(Sfx.ufoFlight);
    onUFO?.call();
  }

  void triggerComet(TileCoordinate coord) {
    audio.playSfx(Sfx.cometFlight);
    onComet?.call(coord);
  }

  void impactComet(TileCoordinate coord) {
    audio.playSfx(Sfx.cometImpact);
    onCometImpact?.call(coord);
  }

  void scorchBlastTiles(Map<TileCoordinate, Offset> pushes, double heat) {
    for (final e in pushes.entries) {
      final tile = boardManager.gridTiles[e.key.row][e.key.col];
      tile.cometHeat = heat;
      tile.cometPushX = e.value.dx;
      tile.cometPushY = e.value.dy;
    }
    gameState.updateUI();
  }

  void impactUFOBeam(
    int beamIndex,
    TileCoordinate coord,
    UFOBeamType beamType,
  ) {
    if (beamType == UFOBeamType.abduct) {
      audio.playSfx(Sfx.ufoAbduct);
    }
    onUFOBeamImpact?.call(beamIndex, coord, beamType);
  }

  void completePowerupAnimation() {
    final target = _powerupTarget;
    if (target != null) {
      boardManager.gridTiles[target.row][target.col].isPowerupTarget = false;
    }
    _isPowerupAnimating = false;
    _powerupIconPosition = null;
    _powerupTarget = null;
    _selectedPowerup = null;
    onPowerupImpact = null;
    _powerupAnimationCompleter?.complete();
    _powerupAnimationCompleter = null;
    notifyListeners();
  }

  void updatePowerupHoverTarget(TileCoordinate? coord) {
    if (_powerupHoverTarget == coord) return;
    _clearPowerupTargetFlags();
    if (coord != null) {
      _powerupHoverTarget = coord;
      boardManager.gridTiles[coord.row][coord.col].isPowerupTarget = true;
      _log.fine(
        'Powerup target set: row=${coord.row}, col=${coord.col}, '
        'token=${_powerupHoverToken + 1}',
      );
    } else {
      _log.fine('Powerup target cleared');
    }
    _powerupHoverToken++;
    notifyListeners();
  }

  void _clearPowerupTargetFlags() {
    if (_powerupHoverTarget != null) {
      boardManager
              .gridTiles[_powerupHoverTarget!.row][_powerupHoverTarget!.col]
              .isPowerupTarget =
          false;
      _powerupHoverTarget = null;
    }
  }

  void cancelPowerupSelection() {
    _log.fine(
      'Cancelling powerup selection: powerup=${_selectedPowerup?.id}, '
      'hasCompleter=${_powerupSelectionCompleter != null}',
    );
    _clearPowerupTargetFlags();
    _powerupSelectionCompleter?.completeError('Cancelled');
    _powerupSelectionCompleter = null;
    _selectedPowerup = null;
    coordinator.resetHintTimer();
    notifyListeners();
  }

  void pauseTimer() => timeManager.pause();
  void resumeTimerOnly() {
    if (!gameState.isPaused && !gameState.isGameOver) timeManager.resume();
  }

  void addTime(int seconds) {
    timeManager.addTime(seconds);
    audio.playSfx(Sfx.bonusChime);
    onTimeBonus?.call(seconds);
    notifyListeners();
  }

  void Function(int amount)? onTimeBonus;

  bool get isGoalComplete => goalManager.isComplete;

  int get secondsRemaining => timeManager.secondsRemaining;
  double get progress => goalManager.progress;
  int get collectedAmount => goalManager.collectedAmount;

  double get crimsonProgress => _crimsonTracker.progress;
  int get crimsonStars => _crimsonTracker.stars;
  int get normalStars => goalManager.calculateStars();
  int get crimsonScore => _crimsonTracker.score;

  void recordCrimsonProgress({
    int extraTargets = 0,
    int tileClears = 0,
    int intrusiveDestroyed = 0,
    int shapeMerges = 0,
    int ghostThreats = 0,
    int blackHoleClears = 0,
    int barberPoleClears = 0,
  }) {
    if (!goalManager.isComplete) return;

    final points =
        extraTargets * level.extraTargetWeight +
        tileClears * level.tileClearWeight +
        intrusiveDestroyed * level.intrusiveWeight +
        shapeMerges * level.shapeMergeWeight +
        ghostThreats * level.ghostDiveWeight +
        blackHoleClears * level.blackHoleWeight +
        barberPoleClears * level.barberPoleWeight;

    if (points > 0) {
      _crimsonTracker.addScore(points);
      notifyListeners();
    }
  }

  void startLevel() {
    if (_isDisposed || _hasStarted) return;
    _hasStarted = true;

    audio.playLevelMusic();
    timeManager.start();
    coordinator.startInitialDrop();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _lifecycleDebounce?.cancel();
    timeManager.dispose();
    gameState.removeListener(notifyListeners);
    gameState.removeListener(_onGameStateChanged);
    lifecycleNotifier.removeListener(_onLifecycleChanged);
    coordinator.dispose();
    announcer.removeListener(notifyListeners);
    for (final token in _powerupTokens.values) {
      token.dispose();
    }
    super.dispose();
  }
}
