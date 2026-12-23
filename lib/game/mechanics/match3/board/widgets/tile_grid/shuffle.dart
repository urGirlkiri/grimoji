import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/game/levels/state.dart';
import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/index.dart';
import 'package:provider/provider.dart';

class ShuffleAnimator extends StatelessWidget {
  const ShuffleAnimator({
    super.key,
    required this.boardWidth,
    required this.child,
  });

  final double boardWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shuffleProgress = context.select<LevelState, double>(
      (s) => s.gameState.shuffleProgress,
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: shuffleProgress),
      duration: TileGrid.shuffleDuration,
      curve: Curves.easeInOutCubic,

      child: child,
      builder: (context, widthFactor, cachedGridStack) {
        final double edgeX = boardWidth * widthFactor;
        

        return Stack(
          children: [
            ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: widthFactor,
                child: SizedBox(width: boardWidth, child: cachedGridStack),
              ),
            ),
            if (widthFactor > 0.0 && widthFactor < 1.0)
              Positioned(
                left: edgeX - 25,
                top: 0,
                bottom: 0,
                width: 30,
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.trueWhite,
                    gradient: LinearGradient(
                      colors: [
                        palette.voidBlack,
                        palette.trueWhite,
                        palette.midnight,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.voidBlack.withValues(alpha: .5),
                        blurRadius: 12,
                        spreadRadius: 2,
                        offset: const Offset(-8, 0),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
