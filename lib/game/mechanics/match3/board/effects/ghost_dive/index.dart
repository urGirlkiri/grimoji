import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ghost_dive/effect.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ghost_dive/animation.dart';

class GhostDiveOverlay extends StatelessWidget {
  final ValueNotifier<List<GhostDiveEffect>> notifier;
  final double tileWidth;
  final double tileHeight;

  const GhostDiveOverlay({
    super.key,
    required this.notifier,
    required this.tileWidth,
    required this.tileHeight,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<GhostDiveEffect>>(
      valueListenable: notifier,
      builder: (context, effects, _) {
        final double stepX = tileWidth + tileSpacingGap;
        final double stepY = tileHeight + tileSpacingGap;

        return Stack(
          clipBehavior: Clip.none,
          children: effects.map((effect) {
            return Positioned(
              key: ValueKey(effect.id),
              left: effect.origin.col * stepX,
              top: effect.origin.row * stepY,
              width: tileWidth,
              height: tileHeight,
              child: GhostDiver(
                effect: effect,
                tileWidth: tileWidth,
                tileHeight: tileHeight,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
