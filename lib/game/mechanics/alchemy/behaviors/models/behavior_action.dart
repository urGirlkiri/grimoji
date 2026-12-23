import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/action_type.dart';

class BehaviorAction {
  final ActionType type;
  final int? x;
  final int? y;
  final GameEmoji? emoji;

  const BehaviorAction({required this.type, this.x, this.y, this.emoji});
}
