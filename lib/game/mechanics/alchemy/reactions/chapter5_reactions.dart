import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/reactions/models/reaction.dart';

class Chapter5Reactions {
  static final Reaction cosmic = Reaction(
    type: ReactionType.cosmic,
    triggers: [Emojis.comet, Emojis.glowingStar],
    transformations: {
      Emojis.sparkles: Emojis.star,
      Emojis.star: Emojis.glowingStar,
      Emojis.crystalBall: Emojis.die,
      Emojis.alien: Emojis.alienMonster,
    },
    aoeRadius: 2,
  );

  static List<Reaction> get all => [cosmic];
}
