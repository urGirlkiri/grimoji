import 'package:grimoji/features/match/board/effects/comet/animation.dart';
import 'package:grimoji/features/match/board/effects/comet/effect.dart';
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

    final boardBox = context.findRenderObject() as RenderBox?;
    final boardOrigin = boardBox?.localToGlobal(Offset.zero) ?? Offset.zero;

    final screen = MediaQuery.sizeOf(context);
    final start = Offset(screen.width + tileWidth, -tileHeight) - boardOrigin;

    return ValueListenableBuilder<List<CometEffect>>(
      valueListenable: notifier,
      builder: (context, effects, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: effects.map((effect) {
            return CometAnimation(
              key: ValueKey(effect.id),
              coord: effect.coord,
              start: start,
              target: Offset(
                effect.coord.col * stepX + tileWidth / 2,
                effect.coord.row * stepY + tileHeight / 2,
              ),
              tileWidth: tileWidth,
            );
          }).toList(),
        );
      },
    );
  }
}
