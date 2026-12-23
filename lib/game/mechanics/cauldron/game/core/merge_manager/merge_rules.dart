import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/merge_manager/emoji_merge.dart';
import 'package:material_ui/material_ui.dart';

class MergeRules {
  const MergeRules._();

  static bool isTierOne(GameEmoji emoji) {
    return emoji == Emojis.droplet || emoji == Emojis.fire;
  }

  static EmojiMerge? forPair(GameEmoji first, GameEmoji second) {
    return switch ((first, second)) {
      (var a, var b)
          when (a == Emojis.droplet && b == Emojis.fire) || (a == Emojis.fire && b == Emojis.droplet) 
          => EmojiMerge(Emojis.windFace, EmojiMerge.basicPoints, accent: const Color(0xFFFFA726),
        ),
      (var a, var b) 
          when a == Emojis.droplet && b == Emojis.droplet 
          => EmojiMerge(Emojis.ocean, EmojiMerge.basicPoints, sizeScale: 1.2, accent: Colors.lightBlueAccent),
      (var a, var b) 
          when a == Emojis.fire && b == Emojis.fire 
          => EmojiMerge(Emojis.collision, EmojiMerge.basicPoints, sizeScale: 1.2, accent: Colors.amber),
      _ => null,
    };
  }
}
