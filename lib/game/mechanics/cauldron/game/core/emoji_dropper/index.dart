import 'package:flame/components.dart';
import 'package:flame_forge2d/forge2d_game.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/constants.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_spawner/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_dropper/line.dart';

class EmojiDropper extends Component with HasGameReference<Forge2DGame> {
  static const bool showHalfLine = false;

  static const double minDropX = -4.5;
  static const double maxDropX = 4.5;

  static const double dropSpawnY = -4.5;
  static const double autoDropInterval = 0.2;

  final PredictionLine predictionLine;
  final EmojiSpawner spawner;

  bool autoDrop = false;
  bool _isHolding = false;
  double _autoDropTimer = 0.0;

  EmojiDropper({required this.predictionLine, required this.spawner});

  void aim(Vector2 screenPosition) {
    final worldPosition = game.camera.globalToLocal(screenPosition);
    final clampedX = worldPosition.x.clamp(minDropX, maxDropX);

    predictionLine.updateLine(
      Vector2(clampedX, dropSpawnY),
      Vector2(clampedX, cauldronBottomY + (showHalfLine ? 2.5 : 0)),
    );
  }

  void press(Vector2 screenPosition) {
    aim(screenPosition);
    _isHolding = autoDrop;

    if (autoDrop) {
      _autoDropTimer = 0;
      _drop();
    }
  }

  void release(Vector2? screenPosition) {
    if (screenPosition != null) aim(screenPosition);
    if (!autoDrop) _drop();
    _isHolding = false;
    _autoDropTimer = 0;
  }

  void cancel() {
    _isHolding = false;
    _autoDropTimer = 0;
  }

  void _drop() {
    final start = predictionLine.start;
    if (start == null) return;

    spawner.spawn(Vector2(start.x, dropSpawnY));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!autoDrop || !_isHolding) return;
    _autoDropTimer += dt;

    if (_autoDropTimer >= autoDropInterval) {
      _autoDropTimer = 0;
      _drop();
    }
  }

}
