import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/levels/models/game_level.dart';
import 'package:grimoji/game/mechanics/alchemy/recipe_book.dart';

class TestLevel {
  static GameLevel create({
    int number = 1,
    int timeLimit = 60,
    GameEmoji? targetEmoji,
    int targetAmount = 10,
    List<GameEmoji>? availableEmojis,
  }) {
    RecipeBook.initialize();

    final allKnownEmojis = RecipeBook.allRecipes
        .map((r) => r.ingredient)
        .toSet()
        .toList();

    return GameLevel(
      number: number,
      timeLimit: timeLimit,
      targetEmoji:
          targetEmoji ??
          (allKnownEmojis.isNotEmpty ? allKnownEmojis.first : Emojis.fire),
      targetAmount: targetAmount,
      availableEmojis:
          availableEmojis ??
          [Emojis.fire, Emojis.rock, Emojis.droplet, Emojis.alien],
    );
  }
}
