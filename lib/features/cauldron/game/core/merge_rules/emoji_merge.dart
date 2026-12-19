import 'package:grimoji/config/emojis/index.dart';

class EmojiMerge {
  final GameEmoji result;
  final int points;
  final double sizeScale;

  const EmojiMerge(
    this.result, 
    this.points, {
      this.sizeScale = 1.0
    });

  static const basicPoints = 10;
}
