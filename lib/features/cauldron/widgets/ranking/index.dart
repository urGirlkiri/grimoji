import 'package:grimoji/features/cauldron/widgets/ranking/card.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:material_ui/material_ui.dart';

class Ranking extends StatelessWidget {
  const Ranking({super.key});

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
    final profile = context.readProfile;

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

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < entries.length; i++)
            RankingCard(
              rank: i + 1,
              avatarName: entries[i].avatarName,
              realName: entries[i].realName,
              score: entries[i].score,
              isUser: entries[i].isUser,
            ),
        ],
      ),
    );
  }
}
