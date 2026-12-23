import 'package:grimoji/game/mechanics/cauldron/widgets/ranking/card.dart';
import 'package:grimoji/game/mechanics/cauldron/widgets/ranking/ellipsis.dart';
import 'package:grimoji/game/profile/controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class Ranking extends StatelessWidget {
  const Ranking({super.key});

  static const topCount = 5;

  static const players = [
    {'name': 'cyber_astronaut', 'realName': 'Zara Flux', 'score': 2400},
    {'name': 'fairy_mage', 'realName': 'Eldrin Moonwhisper', 'score': 1900},
    {'name': 'magma_golem', 'realName': 'Ignatius Stone', 'score': 1500},
    {'name': 'fairy_blade', 'realName': 'Lyra Dawnbringer', 'score': 1200},
    {
      'name': 'paladin_silver',
      'realName': 'Sir Galen Brightshield',
      'score': 980,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();

    final entries = [
      for (final p in players)
        (
          avatarName: p['name'] as String,
          realName: p['realName'] as String,
          score: p['score'] as int,
          isUser: false,
        ),
      (
        avatarName: profile.avatar,
        realName: profile.displayName,
        score: profile.cauldronBestScore,
        isUser: true,
      ),
    ]..sort((a, b) => b.score.compareTo(a.score));

    final userIndex = entries.indexWhere((e) => e.isUser);
    final userRank = userIndex + 1;
    final userNotTop = userRank > topCount;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < topCount; i++)
            RankingCard(
              rank: i + 1,
              avatarName: entries[i].avatarName,
              realName: entries[i].realName,
              score: entries[i].score,
              isUser: entries[i].isUser,
            ),

          if (userNotTop) ...[
            const LeaderboardEllipsis(),
            RankingCard(
              rank: userRank,
              avatarName: entries[userIndex].avatarName,
              realName: entries[userIndex].realName,
              score: entries[userIndex].score,
              isUser: true,
            ),
          ],
        ],
      ),
    );
  }
}
