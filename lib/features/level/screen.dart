import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:grimoji/app/lifecycle.dart' show AppLifecycleStateNotifier;
import 'package:grimoji/config/levels/game_level.dart';
import 'package:grimoji/config/router/routes.dart';
import 'package:grimoji/features/audio/sounds/sfx.dart';
import 'package:grimoji/features/level/controller.dart';
import 'package:grimoji/features/level/state.dart';
import 'package:grimoji/features/level/widgets/confetti.dart';
import 'package:grimoji/features/level/widgets/footer/index.dart';
import 'package:grimoji/features/level/widgets/footer/skip_btn.dart';
import 'package:grimoji/features/level/widgets/header/index.dart';
import 'package:grimoji/features/level/widgets/overlays/level_complete.dart';
import 'package:grimoji/features/level/widgets/overlays/powerup_selection/index.dart';
import 'package:grimoji/features/level/widgets/overlays/skip_fever_cover.dart';
import 'package:grimoji/features/match/board/index.dart';
import 'package:grimoji/features/settings/dialogs/settings.dart';
import 'package:grimoji/features/trailer/controller.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:grimoji/widgets/animations/dialog.dart';
import 'package:grimoji/widgets/dialogs/pause_dialog.dart';
import 'package:grimoji/widgets/dialogs/quit_dialog.dart';
import 'package:grimoji/widgets/responsive_screen.dart';
import 'package:logging/logging.dart' hide Level;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class LevelScreen extends StatefulWidget {
  final GameLevel level;
  final List<String> startingBoosters;
  final bool isTrailer;

  const LevelScreen({
    super.key,
    required this.level,
    this.startingBoosters = const [],
    this.isTrailer = false,
  });

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  bool _duringCelebration = false;
  bool _isQuitDialogOpen = false;
  bool _isPauseDialogOpen = false;
  bool _hasTriggeredFever = false;
  bool _hasSkippedFever = false;
  bool _skipFeverCover = false;

  late final LevelState _levelState;
  final _boardKey = GlobalKey();
  TrailerDriver? _trailerDriver;

  static final _log = Logger('LevelScreen');
  static const _celebrationDuration = Duration(milliseconds: 2000);
  static const _preCelebrationDuration = Duration(milliseconds: 500);

  void _showQuitDialog() {
    if (_isQuitDialogOpen) return;

    setState(() {
      _isQuitDialogOpen = true;
    });

    showAnimatedDialog(
      context,
      QuitDialog(
        onQuit: () {
          GoRouter.of(context).goNamed(
            Routes.levelFail,
            pathParameters: {'level': widget.level.number.toString()},
          );
        },
        onStay: () {},
      ),
    ).then((_) {
      if (mounted) {
        setState(() {
          _isQuitDialogOpen = false;
        });
      }
    });
  }

  void _onPauseState() {
    if (!mounted) return;

    if (_levelState.gameState.isPaused && !_isPauseDialogOpen) {
      _showPauseDialog();
    } else if (!_levelState.gameState.isPaused && _isPauseDialogOpen) {
      Navigator.of(context).pop();
      _isPauseDialogOpen = false;
    }
  }

  void _showPauseDialog() {
    _isPauseDialogOpen = true;

    showAnimatedDialog(
      context,
      PauseDialog(
        onResume: () {},
        onQuit: () {
          if (_levelState.normalStars > 0) {
            _playerWon();
            return;
          }
          GoRouter.of(context).goNamed(
            Routes.levelFail,
            pathParameters: {'level': widget.level.number.toString()},
          );
        },
        onSettings: () {
          showAnimatedDialog(
            context,
            SettingsDialog(level: widget.level.number),
          );
        },
      ),
    ).then((_) {
      if (!mounted) return;

      _isPauseDialogOpen = false;

      if (_levelState.gameState.isPaused) {
        _levelState.coordinator.togglePause();
      }
    });
  }

  Future<void> _playerWon() async {
    if (!mounted) return;

    int normalStars = _levelState.normalStars;
    _log.info(
      'Level ${widget.level.number} won with $normalStars normal stars and ${_levelState.crimsonStars} crimson stars!',
    );

    if (!widget.isTrailer) {
      final levelDataController = context.read<LevelDataController>();
      await levelDataController.saveLevelCompletion(
        widget.level.number,
        normalStars,
        crimsonStars: _levelState.crimsonStars,
      );
    }

    await Future<void>.delayed(_preCelebrationDuration);
    if (!mounted) return;

    setState(() {
      _duringCelebration = true;
    });

    context.readAudio.playSfx(Sfx.congrats);

    await Future<void>.delayed(_celebrationDuration);
    if (!mounted) return;

    GoRouter.of(context).goNamed(
      Routes.levelWon,
      extra: {
        'level': widget.level.number,
        'stars': normalStars,
        'crimsonStars': _levelState.crimsonStars,
      },
    );
  }

  Future<void> _playerFailed() async {
    if (!mounted) return;
    _log.info('Level ${widget.level.number} failed');

    context.readAudio.playSfx(Sfx.fail);

    if (!mounted) return;

    GoRouter.of(context).goNamed(
      Routes.levelFail,
      pathParameters: {'level': widget.level.number.toString()},
    );
  }

  void _skipFever() {
    if (_hasSkippedFever) return;
    _hasSkippedFever = true;
    context.readAudio.playSfx(Sfx.congrats);

    setState(() => _skipFeverCover = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_levelState.skipFeverAndComplete());
    });
  }

  @override
  void initState() {
    super.initState();
    context.readAudio.playLevelMusic();

    _levelState = LevelState(
      onWin: (_) => _playerWon(),
      onLose: _playerFailed,
      level: widget.level,
      audio: context.readAudio,
      lifecycleNotifier: context.read<AppLifecycleStateNotifier>(),
      startingBoosters: widget.startingBoosters,
      isTrailer: widget.isTrailer,
    );

    _levelState.gameState.addListener(_onPauseState);
    _levelState.onPowerupCollected = (powerupId) {
      if (!mounted || widget.isTrailer) return;
      context.readProfile.updatePowerupCount(powerupId, 1);
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.readProfile.markGamePlayed();
      if (widget.isTrailer) {
        _trailerDriver = TrailerDriver(
          levelState: _levelState,
          context: context,
        );
        _trailerDriver!.start();
        return;
      }
      for (final boosterId in widget.startingBoosters) {
        context.readProfile.updatePowerupCount(boosterId, -1);
      }
    });
  }

  @override
  void dispose() {
    _trailerDriver?.dispose();
    _levelState.gameState.removeListener(_onPauseState);
    LevelComOverlay.hide();
    _levelState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: widget.level),
        ChangeNotifierProvider.value(value: _levelState),
      ],
      child: Builder(
        builder: (context) {
          return PopScope(
            canPop: widget.isTrailer,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop || widget.isTrailer) return;

              if (_isQuitDialogOpen) {
                Navigator.of(context).pop();
              } else {
                _showQuitDialog();
              }
            },
            child: IgnorePointer(
              ignoring: _duringCelebration,
              child: Scaffold(
                body: Stack(
                  children: [
                    ResponsiveScreen(
                      topMessageArea: const Header(),
                      squarishMainArea: Stack(
                        children: [
                          Container(key: _boardKey, child: const GameBoard()),
                          if (_skipFeverCover)
                            Positioned.fill(
                              child: Selector<LevelState, bool>(
                                selector: (_, s) => s.gameState.isFeverTime,
                                builder: (_, isFeverTime, _) => isFeverTime
                                    ? const SkipFeverCover()
                                    : const SizedBox.shrink(),
                              ),
                            ),
                        ],
                      ),
                      rectangularMenuArea:
                          Selector<
                            LevelState,
                            ({bool isFeverTime, bool isCollecting})
                          >(
                            selector: (_, state) => (
                              isFeverTime: state.gameState.isFeverTime,
                              isCollecting: state.gameState.isCollectingPowerup,
                            ),
                            builder: (context, flags, child) {
                              final isFeverSkip =
                                  flags.isFeverTime && !flags.isCollecting;
                              final showTrailerSkip =
                                  widget.isTrailer && !flags.isFeverTime;
                              final showFooter =
                                  (!flags.isFeverTime || flags.isCollecting) &&
                                  !showTrailerSkip;
                              final showSkip = isFeverSkip || showTrailerSkip;
                              return Stack(
                                children: [
                                  Opacity(
                                    opacity: showFooter ? 1.0 : 0.0,
                                    child: IgnorePointer(
                                      ignoring: !showFooter,
                                      child: const Footer(),
                                    ),
                                  ),
                                  if (showSkip)
                                    Positioned.fill(
                                      child: Center(
                                        child: SkipBtn(
                                          onSkip: widget.isTrailer
                                              ? () =>
                                                    context.go(Routes.homeRoute)
                                              : _skipFever,
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                      mobileBackgroundImage: const AssetImage(
                        'assets/images/level/game.png',
                      ),
                      desktopBackgroundImage: const AssetImage(
                        'assets/images/level/large_game.png',
                      ),
                    ),
                    SizedBox.expand(
                      child: Visibility(
                        visible: _duringCelebration,
                        child: IgnorePointer(
                          child: Confetti(isStopped: !_duringCelebration),
                        ),
                      ),
                    ),

                    PowerupSelectionOverlay(boardKey: _boardKey),

                    Selector<
                      LevelState,
                      ({
                        bool isGoalComplete,
                        bool isPaused,
                        bool isFeverTime,
                        bool isFeverComplete,
                      })
                    >(
                      selector: (_, state) => (
                        isGoalComplete: state.isGoalComplete,
                        isPaused: state.gameState.isPaused,
                        isFeverTime: state.gameState.isFeverTime,
                        isFeverComplete: state.gameState.isFeverComplete,
                      ),
                      builder: (context, flags, child) {
                        final (
                          :isGoalComplete,
                          :isPaused,
                          :isFeverTime,
                          :isFeverComplete,
                        ) = flags;

                        if (!isGoalComplete) return const SizedBox.shrink();

                        final controller = context.read<LevelDataController>();
                        final isFirstTime = !controller.isLevelCompleted(
                          widget.level.number,
                        );

                        if (!_hasTriggeredFever) {
                          _hasTriggeredFever = true;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _levelState.startFeverSequence();
                          });
                        }

                        final shouldShowLevelComplete =
                            !isPaused &&
                            isFirstTime &&
                            !isFeverTime &&
                            !isFeverComplete &&
                            !widget.isTrailer;

                        if (shouldShowLevelComplete &&
                            LevelComOverlay.currentEntry == null) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            if (LevelComOverlay.currentEntry == null) {
                              LevelComOverlay.show(context);
                            }
                          });
                        } else if (!shouldShowLevelComplete &&
                            LevelComOverlay.currentEntry != null) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            LevelComOverlay.hide();
                          });
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
