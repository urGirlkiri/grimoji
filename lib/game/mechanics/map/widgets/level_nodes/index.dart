import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/levels/models/game_level.dart';
import 'package:grimoji/game/levels/chapters/index.dart';
import 'package:grimoji/game/levels/controller.dart';
import 'package:grimoji/game/mechanics/map/models/projection.dart';
import 'package:grimoji/game/mechanics/map/models/level_node.dart' as type;
import 'package:grimoji/game/mechanics/map/physics.dart';
import 'package:grimoji/game/mechanics/map/state.dart';
import 'package:grimoji/game/mechanics/map/widgets/level_nodes/node/index.dart';
import 'package:provider/provider.dart';


class LevelNodes extends StatelessWidget {
  final double roadCenter;
  final double screenWidth;
  final double screenHeight;

  const LevelNodes({
    super.key,
    required this.roadCenter,
    required this.screenWidth,
    required this.screenHeight,
  });

  static const double _nodeSquashY = 0.55;

  @override
  Widget build(BuildContext context) {
    final levelData = context.watch<LevelDataController>();
    final mapState = context.watch<MapState>();
    if (!levelData.isInitialized) {
      return const SizedBox();
    }

    final List<Widget> visibleNodes = [];
    final List<MapEntry<type.LevelNode, Projection>> projectedNodes = [];

    for (final node in mapState.lvNodes) {
      final Projection proj = WorldPhysics.project(
        worldX: roadCenter,
        worldZ: node.worldZ,
        cameraZ: mapState.cameraZ,
        screenWidth: screenWidth,
        screenHeight: screenHeight,
      );

      if (proj.isVisible) {
        projectedNodes.add(MapEntry(node, proj));
      }
    }

    projectedNodes.sort((a, b) {
      return b.value.depth.compareTo(a.value.depth);
    });

    for (final data in projectedNodes) {
      final type.LevelNode node = data.key;
      final Projection proj = data.value;
      final GameLevel level = gameLevels[node.levelNumber - 1];

      final bool isUnlocked =
          node.levelNumber == 1 ||
          levelData.isLevelCompleted(node.levelNumber - 1);

      const double baseSize = 100.0;

      visibleNodes.add(
        Positioned(
          left: proj.x - (baseSize / 2),
          top: proj.y - (baseSize / 2),
          child: Opacity(
            opacity: proj.opacity,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                proj.scale,
                proj.scale * _nodeSquashY,
                1.0,
              ),
              child: LevelNode(
                level: level,
                stars: levelData.getStars(node.levelNumber),
                crimsonStars: levelData.getCrimsonStars(node.levelNumber),
                cacheSize: baseSize,
                isUnlocked: isUnlocked,
              ),
            ),
          ),
        ),
      );
    }

    return Stack(children: [...visibleNodes]);
  }
}
