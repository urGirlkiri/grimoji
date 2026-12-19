import 'package:grimoji/config/emojis/index.dart';
import 'package:material_ui/material_ui.dart';

class EmojiMerge {
  final GameEmoji result;
  final int points;
  final double sizeScale;
  final Color accent;

  const EmojiMerge(
    this.result,
    this.points, {
    this.sizeScale = 1.0,
    this.accent = Colors.blue,
  });

  static const basicPoints = 10;
}
