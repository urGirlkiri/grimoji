import 'package:grimoji/game/levels/models/powerup_handler.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/blood.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/comet/index.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/hourglass.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/punch.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/testtube/index.dart';
import 'package:grimoji/game/levels/widgets/footer/powerups/ufo/index.dart';

class PowerupHandlerRegistry {
  static final Map<String, PowerupHandler> _handlers = {
    'hourglass': HourglassHandler(),
    'boxing_glove': PunchHandler(),
    'blood': BloodHandler(),
    'test_tube': TestTubeHandler(),
    'ufo': UFOHandler(),
    'comet': CometHandler(),
  };

  static PowerupHandler? get(String id) => _handlers[id];
}
