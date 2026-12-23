import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/recipes/models/recipe.dart';

final List<Recipe> chapter1Recipes = [
  Recipe(ingredient: Emojis.droplet, requiredAmount: 3, yields: Emojis.ocean),
  Recipe(ingredient: Emojis.leaflessTree, requiredAmount: 3, yields: Emojis.fire),
  Recipe(ingredient: Emojis.fire, requiredAmount: 4, yields: Emojis.bomb),

  Recipe(ingredient: Emojis.leafyGreen, requiredAmount: 4, yields: Emojis.mushroom),
  Recipe(ingredient: Emojis.worm, requiredAmount: 3, yields: Emojis.bug),

  Recipe(ingredient: Emojis.poultryLeg, requiredAmount: 3, yields: Emojis.bone),
  Recipe(ingredient: Emojis.bone, requiredAmount: 3, yields: Emojis.poultryLeg),
  Recipe(ingredient: Emojis.bone, requiredAmount: 4, yields: Emojis.skull),

  Recipe(ingredient: Emojis.bandagedHeart, requiredAmount: 4, yields: Emojis.anatomicalHeart),
  
  Recipe(ingredient: Emojis.sparkles, requiredAmount: 4, yields: Emojis.crystalBall),
];