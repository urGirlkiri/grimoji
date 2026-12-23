import 'package:flutter/widgets.dart';
import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:grimoji/widgets/animated/animated_dots.dart';
import 'package:grimoji/widgets/custom/emoji_widget.dart';

class SkipFeverCover extends StatelessWidget {
  const SkipFeverCover({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = context.globalScale;

    return AbsorbPointer(
      child: Container(
        color: palette.voidBlack.withValues(alpha: 0.92),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmojiWidget.lottie(
                emoji: Emojis.hourglassNotDone,
                size: 90 * scale,
                animate: true,
              ),
              SizedBox(height: 14 * scale),
              AnimatedDots(
                base: 'Calculating final score',
                style: context.theme.textTheme.bodySmall?.copyWith(
                  color: palette.slate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
