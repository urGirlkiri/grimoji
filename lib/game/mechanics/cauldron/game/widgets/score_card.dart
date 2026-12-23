import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/state.dart';
import 'package:grimoji/game/profile/controller.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:grimoji/widgets/custom/emoji_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ScoreCard extends StatelessWidget {
  const ScoreCard({super.key});

  @override
  Widget build(BuildContext context) {
    final highScore = context.select<ProfileController, int>(
      (p) => p.cauldronBestScore,
    );

    final scale = context.globalScale;
    final score = context.select<CauldronState, int>((s) => s.score);
    final displayBest = score > highScore ? score : highScore;
    final isBeatingBest = highScore > 0 && score > highScore;
    return Container(
      width: 150 * scale,
      padding: EdgeInsets.symmetric(
        horizontal: 16 * scale,
        vertical: 6 * scale,
      ),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          palette.dusk.withValues(alpha: 0.15),
          palette.twilight,
        ),
        borderRadius: BorderRadius.circular(20 * scale),
        border: Border.all(
          color: palette.slate.withValues(alpha: 0.1),
          width: 1,
        ),
        image: DecorationImage(
          image: const AssetImage('assets/images/goth_emo.png'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            palette.voidBlack.withValues(alpha: 0.05),
            BlendMode.dstATop,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: palette.voidBlack,
            offset: Offset(0, 6 * scale),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(score.toString(), style: context.theme.textTheme.headlineSmall),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EmojiWidget.svg(
                emoji: Emojis.moai,
                size: 30 * context.globalScale,
              ),
              const SizedBox(width: 3),
              Text(
                displayBest.toString(),
                style: context.theme.textTheme.bodyMedium?.copyWith(
                  color: isBeatingBest ? palette.crimson : null,
                  fontWeight: isBeatingBest ? FontWeight.w900 : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
