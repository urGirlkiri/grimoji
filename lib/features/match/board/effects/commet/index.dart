import 'package:grimoji/features/match/board/effects/commet/animation.dart';
import 'package:grimoji/features/match/board/effects/commet/effect.dart';
import 'package:grimoji/features/match/constants.dart';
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
            return Positioned(
              key: ValueKey(effect.id),
              left: effect.coord.col * stepX,
              top: effect.coord.row * stepY,
              width: tileWidth,
              height: tileHeight,
              child: CometAnimation(
                coord: effect.coord,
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
