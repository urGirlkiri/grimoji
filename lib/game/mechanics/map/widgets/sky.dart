import 'package:material_ui/material_ui.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/widgets/custom/emoji_widget.dart';

class Sky extends StatelessWidget {
  const Sky({super.key});

  static const size = 65.0;
  static const opacity = 0.05;
  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          EmojiWidget.lottie(emoji: Emojis.rainCloud, size: size),
          EmojiWidget.lottie(emoji: Emojis.cloudWithLightning, size: size),
          EmojiWidget.lottie(emoji: Emojis.rainCloud, size: size),
        ],
      ),
    );
  }
}
