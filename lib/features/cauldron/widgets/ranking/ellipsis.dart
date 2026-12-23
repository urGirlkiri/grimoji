import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:material_ui/material_ui.dart';

class LeaderboardEllipsis extends StatelessWidget {
  const LeaderboardEllipsis({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = context.globalScale;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: palette.dusk,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Global leaderboard coming soon',
              textAlign: TextAlign.center,
              style: context.theme.textTheme.bodyMedium?.copyWith(
                color: palette.moonlight,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      },
      child: SizedBox(
        width: 64 * scale,
        child: Center(
          child: Text(
            '…',
            style: context.theme.textTheme.headlineSmall?.copyWith(
              color: palette.slate,
              fontWeight: FontWeight.w800,
              fontSize: 32 * scale
            ),
          ),
        ),
      ),
    );
  }
}
