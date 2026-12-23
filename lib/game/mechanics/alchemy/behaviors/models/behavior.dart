import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior_action.dart';
import 'package:grimoji/game/mechanics/alchemy/reactions/models/reaction.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';
import 'package:grimoji/game/levels/models/game_level.dart';

abstract class EmojiBehavior {
  bool get isIntrusive => false;

  List<BehaviorAction> onTurnEnd(int x, int y) => [];

  Future<List<BehaviorAction>> onTurnEndWithBoard(
    int x,
    int y,
    List<List<Tile>> board,
    GameLevel level,
  ) async => [];

  List<BehaviorAction> onMatched(int x, int y) => [];

  List<BehaviorAction> onBlastNearby(int x, int y, ReactionType reactionType) =>
      [];

  List<BehaviorAction> onSwipedWith(int x, int y, GameEmoji targetEmoji) => [];

  List<BehaviorAction> onTapped(int x, int y) => [];
}
