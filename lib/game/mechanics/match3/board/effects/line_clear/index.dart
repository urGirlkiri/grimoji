import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/line_clear/effect.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/line_clear/animation.dart';

class LineClearOverlay extends StatelessWidget {
  final ValueNotifier<List<LineClearEffect>> notifier;
  final double tileWidth;
  final double tileHeight;
  final int cols;
  final int rows;

  const LineClearOverlay({
    super.key,
    required this.notifier,
    required this.tileWidth,
    required this.tileHeight,
    required this.cols,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<LineClearEffect>>(
      valueListenable: notifier,
      builder: (context, effects, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: effects.map((effect) {
            return ClearBeam(
              key: ValueKey(effect.id),
              tileWidth: tileWidth,
              tileHeight: tileHeight,
              cols: cols,
              rows: rows,
              isHorizontal: effect.isHorizontal,
              triggerRow: effect.row,
              triggerCol: effect.col,
            );
          }).toList(),
        );
      },
    );
  }
}
