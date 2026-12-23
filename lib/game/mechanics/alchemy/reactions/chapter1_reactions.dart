import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/reactions/models/reaction.dart';

class Chapter1Reactions {
  static final Reaction explosive = Reaction(
    type: ReactionType.explosive,
    triggers: [Emojis.bomb],
    transformations: {
      Emojis.skull: Emojis.ghost,
      // Emojis.bone: Emojis.ghost,
      // Emojis.spider: Emojis.cloud,
    },
    aoeRadius: 1,
  );

  static List<Reaction> get all => [explosive];
}
