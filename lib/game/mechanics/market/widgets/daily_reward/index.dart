import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/profile/controller.dart';
import 'package:provider/provider.dart';
import 'package:grimoji/game/mechanics/market/widgets/daily_reward/state.dart';

class DailyRewardCard extends StatelessWidget {
  const DailyRewardCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<ProfileController, bool>(
      selector: (_, profile) => profile.canClaimDaily(),
      builder: (context, canClaim, _) {
        return RewardTicker(canClaim: canClaim);
      },
    );
  }
}
