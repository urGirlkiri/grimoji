import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/action_type.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior_action.dart';
import 'package:grimoji/config/emojis/index.dart';

class WheelBehavior extends EmojiBehavior {
  static final emoji = Emojis.wheel;
  static const _action = BehaviorAction(type: ActionType.wheelRoll);

  @override
  List<BehaviorAction> onMatched(int x, int y) => [_action];

  @override
  List<BehaviorAction> onSwipedWith(int x, int y, GameEmoji targetEmoji) => [
    _action,
  ];

  @override
  List<BehaviorAction> onTapped(int x, int y) => [_action];
}
