import 'package:flame/game.dart';
import 'package:go_router/go_router.dart';
import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/dialogs/game_over.dart';
import 'package:grimoji/game/mechanics/cauldron/game/state.dart';
import 'package:grimoji/game/mechanics/cauldron/game/widgets/bottom_powerups.dart';
import 'package:grimoji/game/mechanics/cauldron/game/widgets/next_card.dart';
import 'package:grimoji/game/mechanics/cauldron/game/widgets/score_card.dart';
import 'package:grimoji/game/profile/controller.dart';
import 'package:grimoji/game/settings/dialogs/settings.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:grimoji/widgets/animations/dialog.dart';
import 'package:grimoji/widgets/custom/app_icon.dart';
import 'package:grimoji/widgets/dialogs/pause_dialog.dart';
import 'package:grimoji/widgets/dialogs/quit_dialog.dart';
import 'package:grimoji/widgets/responsive_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CauldronPlayScreen extends StatefulWidget {
  const CauldronPlayScreen({super.key});

  @override
  State<CauldronPlayScreen> createState() => _CauldronPlayScreenState();
}

class _CauldronPlayScreenState extends State<CauldronPlayScreen> {
  late final CauldronGame _game;
  late final CauldronState _gameState;
  late final ProfileController _profile;

  bool _isGameInitialized = false;
  bool _isPauseDialogOpen = false;
  bool _isQuitDialogOpen = false;
  bool _gameOverDialogShown = false;
  bool _auto = false;

  @override
  void initState() {
    super.initState();
    _gameState = CauldronState();
    _gameState.addListener(_onGameStateChanged);
  }

  void _onGameStateChanged() {
    if (_gameState.isGameOver) {
      if (!_gameOverDialogShown && mounted) {
        _gameOverDialogShown = true;
        _showGameOverDialog();
      }
    } else {
      _gameOverDialogShown = false;
    }
  }

  void _showGameOverDialog() {
    final score = _gameState.score;
    final isNewBest = score > 0 && score > _profile.cauldronBestScore;

    context.readProfile.recordCauldronScore(score);
    showAnimatedDialog(
      context,
      GameOverDialog(
        score: score,
        isNewBest: isNewBest,
        onRetry: () {
          _game.reset();
        },
        onQuit: () {
          context.pop();
        },
      ),
      barrierDismissible: false,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isGameInitialized) {
      _profile = context.readProfile;
      _game = CauldronGame(
        colorScheme: context.theme.colorScheme,
        globalScale: context.globalScale,
        context: context,
        gameState: _gameState,
        audio: context.readAudio,
      );
      _isGameInitialized = true;
    }
  }

  void _showPauseDialog() {
    if (_isPauseDialogOpen) return;
    setState(() => _isPauseDialogOpen = true);
    _game.pauseEngine();

    showAnimatedDialog(
      context,
      PauseDialog(
        onResume: () => _game.resumeEngine(),
        onQuit: () {
          context.pop();
        },
        onSettings: () {
          showAnimatedDialog(context, const SettingsDialog());
        },
      ),
    ).then((_) {
      if (!mounted) return;
      if (_game.paused) _game.resumeEngine();
      setState(() => _isPauseDialogOpen = false);
    });
  }

  void _showQuitDialog() {
    if (_isQuitDialogOpen) return;
    setState(() => _isQuitDialogOpen = true);
    _game.pauseEngine();

    showAnimatedDialog(
      context,
      QuitDialog(
        onQuit: () {
          context.pop();
        },
        onStay: () => _game.resumeEngine(),
      ),
      barrierDismissible: true,
    ).then((_) {
      if (!mounted) return;
      if (_game.paused) _game.resumeEngine();
      setState(() => _isQuitDialogOpen = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _gameState,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (_isQuitDialogOpen) {
            Navigator.of(context).pop();
            _game.resumeEngine();
            setState(() {});
          } else {
            _showQuitDialog();
          }
        },
        child: Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/emo.png'),
                fit: BoxFit.cover,
              ),
            ),
            child: ResponsiveScreen(
              topMessageArea: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: ShapeDecoration(
                  color: palette.twilight,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: AppIcon(
                        size: 50 * context.globalScale,
                        fileName: _game.paused ? 'resume' : 'pause',
                        enableAnimation: false,
                        onTap: () {
                          if (_game.paused) {
                            if (_isPauseDialogOpen) {
                              Navigator.of(context).pop();
                            }
                            _game.resumeEngine();
                          } else {
                            _showPauseDialog();
                          }
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Flexible(
                      flex: 2,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ScoreCard(),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: NextCard(),
                      ),
                    ),
                  ],
                ),
              ),
              squarishMainArea: Stack(
                clipBehavior: Clip.none,
                children: [
                  GameWidget(
                    game: _game,
                    loadingBuilder: (context) => Center(
                      child: AspectRatio(
                        aspectRatio: 10.5125 / 9.573,
                        child: Image.asset(
                          'assets/images/cauldron/Cauldron.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Switch(
                          value: _auto,
                          onChanged: (bool val) {
                            setState(() {
                              _auto = val;
                              _game.dropper.autoDrop = val;
                            });
                          },
                        ),
                        Text(
                          'Auto',
                          style: context.theme.textTheme.bodyLarge!.copyWith(
                            color: _auto ? palette.moonlight : palette.slate,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              rectangularMenuArea: const BottomPowerups(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _gameState.removeListener(_onGameStateChanged);
    _profile.recordCauldronScore(_gameState.score);
    _gameState.dispose();
    _game.dispose();
    _isGameInitialized = false;
    super.dispose();
  }
}
