import 'package:material_ui/material_ui.dart';
import 'package:grimoji/config/constants.dart';
import 'package:grimoji/game/mechanics/map/painters/ground.dart';
import 'package:grimoji/game/mechanics/map/widgets/decorations/index.dart';
import 'package:grimoji/game/mechanics/map/painters/road/index.dart';
import 'package:grimoji/game/mechanics/map/painters/road/stripe.dart';
import 'package:grimoji/game/mechanics/map/state.dart';
import 'package:grimoji/config/routes/layout/shell_tab.dart';
import 'package:grimoji/game/mechanics/map/widgets/level_nodes/index.dart';
import 'package:grimoji/game/mechanics/map/widgets/sky.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:provider/provider.dart';

class MapWidget extends StatefulWidget {
  const MapWidget({super.key});

  static const double _roadCenter = 2;

  @override
  State<MapWidget> createState() => _MapWidgetState();
}

class _MapWidgetState extends State<MapWidget> {
  bool? _wasActive;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<MapState>().goToCurrentLv(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shell = ShellTabScope.maybeOf(context);
    final isActive = shell?.isBranchActive(0) ?? true;
    if (isActive && _wasActive != true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<MapState>().goToCurrentLv();
      });
    }
    _wasActive = isActive;
  }

  @override
  Widget build(BuildContext context) {
    final scale = context.globalScale;
    final state = context.watch<MapState>();
    return LayoutBuilder(
      builder: (context, constraints) {
        final double screenWidth = constraints.maxWidth;
        final double screenHeight = constraints.maxHeight;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragUpdate: state.handlePanUpdate,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: mapSkyColor,
            child: Stack(
              children: [
                const Sky(),

                CustomPaint(
                  size: Size(screenWidth, screenHeight),
                  painter: GroundPainter(),
                ),
                Decorations(width: screenWidth, height: screenHeight),
                IgnorePointer(
                  child: CustomPaint(
                    size: Size(screenWidth, screenHeight),
                    painter: RoadPainter(
                      center: MapWidget._roadCenter,
                      maxZ: state.maxWorldZ,
                      cameraZ: state.cameraZ,
                      scale: scale,
                    ),
                  ),
                ),
                IgnorePointer(
                  child: CustomPaint(
                    size: Size(screenWidth, screenHeight),
                    painter: RoadStripePainter(
                      center: MapWidget._roadCenter,
                      maxZ: state.maxWorldZ,
                      cameraZ: state.cameraZ,
                      scale: scale,
                    ),
                  ),
                ),
                LevelNodes(
                  roadCenter: MapWidget._roadCenter,
                  screenWidth: screenWidth,
                  screenHeight: screenHeight,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
