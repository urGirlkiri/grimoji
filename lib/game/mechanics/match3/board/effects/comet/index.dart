import 'package:grimoji/game/mechanics/match3/board/effects/comet/animation.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/comet/effect.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:material_ui/material_ui.dart';

class CometOverlay extends StatelessWidget {
  final ValueNotifier<List<CometEffect>> notifier;
  final double tileWidth;
  final double tileHeight;

  const CometOverlay({
    super.key,
    required this.notifier,
    required this.tileWidth,
    required this.tileHeight,
  });

  @override
  Widget build(BuildContext context) {
    final double stepX = tileWidth + tileSpacingGap;
    final double stepY = tileHeight + tileSpacingGap;

    return ValueListenableBuilder<List<CometEffect>>(
      valueListenable: notifier,
      builder: (context, effects, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: effects.map((effect) {
            final blastTiles = <TileCoordinate, Offset>{};
            for (var dr = -cometBlastRadius; dr <= cometBlastRadius; dr++) {
              for (var dc = -cometBlastRadius; dc <= cometBlastRadius; dc++) {
                final r = effect.coord.row + dr;
                final c = effect.coord.col + dc;
                if (r < 0 ||
                    r >= BoardManager.rows ||
                    c < 0 ||
                    c >= BoardManager.cols) {
                  continue;
                }
                
                blastTiles[TileCoordinate(row: r, col: c)] = Offset(
                  c * stepX,
                  r * stepY,
                );
              }
            }

            final target = Offset(
              effect.coord.col * stepX + tileWidth / 2,
              effect.coord.row * stepY + tileHeight / 2,
            );

            final topLeft = Offset(-tileWidth, -tileHeight);
            final topRight = Offset(BoardManager.cols * stepX, -tileHeight);
            final start =
                (topRight.dx - target.dx).abs() >=
                    (topLeft.dx - target.dx).abs()
                ? topRight
                : topLeft;

            return CometAnimation(
              key: ValueKey(effect.id),
              coord: effect.coord,
              start: start,
              target: target,
              tileWidth: tileWidth,
              tileHeight: tileHeight,
              blastTiles: blastTiles,
            );
          }).toList(),
        );
      },
    );
  }
}
