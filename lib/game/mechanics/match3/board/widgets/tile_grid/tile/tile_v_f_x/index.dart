import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/alchemy/reactions/models/reaction.dart';
import 'package:grimoji/game/mechanics/alchemy/recipe_book.dart';
import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/tile/tile_v_f_x/explosion.dart';
import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/tile/tile_v_f_x/match.dart';
import 'package:grimoji/game/mechanics/match3/board/widgets/tile_grid/tile/tile_v_f_x/poop_smoke/index.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';
import 'package:material_ui/material_ui.dart';

class TileVFX extends StatelessWidget {
  final Tile tile;
  final GameEmoji displayEmoji;
  final double tWidth;

  const TileVFX({
    super.key,
    required this.tile,
    required this.displayEmoji,
    required this.tWidth,
  });

  @override
  Widget build(BuildContext context) {
    final reaction = RecipeBook.getReactionFor(displayEmoji);
    final isExplosive =
        reaction != null && reaction.type == ReactionType.explosive;

    if (tile.isExploding) {
      return isExplosive
          ? TileExplosion(size: tWidth)
          : TileMatch(size: tWidth, color: palette.mist);
    }

    if (displayEmoji == Emojis.poop) {
      return PoopSmoke(size: tWidth);
    }

    return const SizedBox.shrink();
  }
}
