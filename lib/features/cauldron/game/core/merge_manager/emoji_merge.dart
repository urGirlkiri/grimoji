import 'dart:ui';

import 'package:grimoji/config/emojis/index.dart';

class EmojiMerge {
  final GameEmoji result;
  final int points;
  final double sizeScale;
  final Color accent;

  const EmojiMerge(
    this.result,
    this.points, {
    this.sizeScale = 1.0,
    this.accent = const Color(0xFF29B6F6),
  });

  static const basicPoints = 10;
}
