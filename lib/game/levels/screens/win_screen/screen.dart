import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/game/mechanics/alchemy/recipes/models/recipe.dart';
import 'package:grimoji/game/audio/sounds/sfx.dart';
import 'package:provider/provider.dart';
import 'package:grimoji/game/levels/controller.dart';
import 'package:grimoji/game/levels/chapters/index.dart';
import 'package:grimoji/config/routes/index.dart';
import 'package:grimoji/game/mechanics/alchemy/recipe_book.dart';
import 'package:grimoji/game/levels/screens/win_screen/flying_star.dart';
import 'package:grimoji/utils/context_data.dart';

class WinGameScreen extends StatefulWidget {
  final int level;
  final int stars;
  final int crimsonStars;

  const WinGameScreen({
    super.key,
    required this.level,
    required this.stars,
    this.crimsonStars = 0,
  });

  @override
  State<WinGameScreen> createState() => _WinGameScreenState();
}

class _WinGameScreenState extends State<WinGameScreen> {
  bool _isNewUnlock = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.readAudio.playMenuMusic();
      context.readAudio.playSfx(Sfx.celebration);
      context.readProfile.markGamePlayed();

      if (widget.level == 1) {
        context.readProfile.markTutorialComplete();
      }

      final level = gameLevels.firstWhere((l) => l.number == widget.level);
      final recipe = RecipeBook.allRecipes.cast<Recipe?>().firstWhere(
        (r) => r!.yields == level.targetEmoji,
        orElse: () => null,
      );

      if (recipe != null) {
        if (!context.readProfile.isRecipeUnlocked(recipe.id)) {
          _isNewUnlock = true;
          context.readProfile.unlockRecipe(recipe.id);
          context.readProfile.stageRecipeCollection(recipe.id);
        }
      }

      Future.delayed(const Duration(milliseconds: 1800), () {
        if (mounted) {
          _redirectToNext(context);
        }
      });
    });
  }

  void _redirectToNext(BuildContext context) {
    final nextLevelNumber = widget.level + 1;
    final hasNextLevel = gameLevels.any((l) => l.number == nextLevelNumber);

    final level = gameLevels.firstWhere((l) => l.number == widget.level);
    final recipe = RecipeBook.allRecipes.cast<Recipe?>().firstWhere(
      (r) => r!.yields == level.targetEmoji,
      orElse: () => null,
    );

    context.read<LevelDataController>().triggerAutoOpenLevel(
      nextLevelNumber,
      _isNewUnlock ? level.targetEmoji : null,
      recipeId: _isNewUnlock ? recipe?.id : null,
    );

    if (hasNextLevel) {
      GoRouter.of(context).goNamed(Routes.map);
    } else {
      GoRouter.of(context).goNamed(Routes.map);
    }
  }

  void _navigateToMap() {
    GoRouter.of(context).goNamed(Routes.map);
  }

  @override
  Widget build(BuildContext context) {
    

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _navigateToMap();
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/emo.png',
                  fit: BoxFit.cover,
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 100.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'VICTORY!!',
                        style: context.theme.textTheme.headlineLarge!.copyWith(
                          color: palette.moonlightSoft,
                        ),
                      ).animate().scale(
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.elasticOut,
                        begin: const Offset(0.0, 0.0),
                        end: const Offset(1.0, 1.0),
                      ),

                      const SizedBox(height: 40),

                      SizedBox(
                        height: 200,
                        width: double.infinity,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            for (int i = 0; i < widget.stars; i++)
                              FlyingStar(
                                index: i,
                                total: widget.stars,
                                crimson: i < widget.crimsonStars,
                              ),
                          ],
                        ),
                      ),

                      Flexible(
                        child: Image.asset(
                          "assets/mascot/celebration.webp",
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
