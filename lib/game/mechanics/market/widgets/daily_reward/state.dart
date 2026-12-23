import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/config/routes/layout/shell_tab.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:grimoji/game/mechanics/market/widgets/daily_reward/content.dart';

class RewardTicker extends StatefulWidget {
  final bool canClaim;

  const RewardTicker({super.key, required this.canClaim});

  @override
  State<RewardTicker> createState() => _RewardTickerState();
}

class _RewardTickerState extends State<RewardTicker>
    with WidgetsBindingObserver {
  static const int _marketBranchIndex = 3;
  Timer? _timer;
  late bool _canClaim = widget.canClaim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshClaimState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant RewardTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.canClaim != widget.canClaim) {
      _canClaim = widget.canClaim;
      _syncTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshClaimState();
      _syncTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _refreshClaimState() {
    if (!mounted) return;
    final profile = context.readProfile;
    final canClaimNow = widget.canClaim || profile.canClaimDaily();
    if (canClaimNow != _canClaim) {
      setState(() => _canClaim = canClaimNow);
    }
  }

  void _syncTimer() {
    final isMarketTab =
        ShellTabScope.maybeOf(context)?.isBranchActive(_marketBranchIndex) ??
        true;

    if (!isMarketTab || _canClaim) {
      _timer?.cancel();
      _timer = null;
      return;
    }

    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _refreshClaimState();
      if (_canClaim) {
        _syncTimer();
      } else {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.readProfile;
    final timeUntil = profile.timeUntilNextDailyClaim();

    return CardContent(
      canClaim: _canClaim,
      timeUntil: timeUntil,
      onClaimPressed: () async {
        final isFirstClaim = profile.lastDailyClaimTime == 0;
        if (isFirstClaim) {
          final settings = context.readSettings;
          final reminder = context.readDailyClaimReminder;
          final granted = await reminder.requestPermission();
          final enabled = granted && await reminder.areNotificationsEnabled();
          if (enabled) {
            await reminder.service.requestExactAlarmPermission();
            await settings.setDailyClaimReminderOn(true);
          }
        }
        if (!context.mounted) return;
        profile.claimDailyReward();
        _showSnackBar(context, "Claimed +15 Dices!");
      },
      onLockedPressed: (String timeInTxt) {
        _showSnackBar(context, "Daily Claim available in $timeInTxt");
      },
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: palette.slate,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          message,
          style: context.theme.textTheme.bodyMedium?.copyWith(
            color: palette.trueWhite,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
