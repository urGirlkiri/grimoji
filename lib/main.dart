import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:grimoji/config/routes/index.dart';
import 'package:grimoji/config/routes/router.dart';
import 'package:grimoji/game/index.dart';
import 'package:grimoji/game/levels/models/level_data.dart';
import 'package:grimoji/game/mechanics/alchemy/recipe_book.dart';
import 'package:grimoji/game/mechanics/market/scroll_controller.dart';
import 'package:grimoji/game/profile/controller.dart';
import 'package:grimoji/game/profile/models/profile_data.dart';
import 'package:grimoji/game/profile/persistance/hive.dart';
import 'package:grimoji/game/settings/controller.dart';
import 'package:grimoji/game/settings/models/settings_data.dart';
import 'package:grimoji/services/api_client/auth.dart';
import 'package:grimoji/services/api_client/index.dart';
import 'package:grimoji/services/notifications/daily_claim.dart';
import 'package:grimoji/services/session/guest.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

void main() async {
  Logger.root.level = kDebugMode ? Level.FINE : Level.INFO;
  Logger.root.onRecord.listen((record) {
    dev.log(
      record.message,
      time: record.time,
      level: record.level.value,
      name: record.loggerName,
    );
  });

  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(isOptional: true);
  final api = ApiClient();

  unawaited(
    api.health().then(
      (dto) => dev.log(
        dto == null
            ? 'server unreachable, playing offline only!'
            : 'server online: ${dto.service} v${dto.version}',
        name: 'ApiClient',
      ),
    ),
  );

  if (kIsWeb) {
    await Hive.initFlutter();
  } else {
    final appDir = await getApplicationSupportDirectory();
    await Hive.initFlutter(appDir.path);
  }

  Hive.registerAdapter(SettingsDataAdapter());
  Hive.registerAdapter(LevelDataAdapter());
  Hive.registerAdapter(ProfileDataAdapter());

  await Hive.openBox<SettingsData>('settings');
  await Hive.openBox<LevelData>('level_data');
  await Hive.openBox<ProfileData>('player_profile');
  await Hive.openBox<int>('launch_state');

  final session = await GuestSession.open(AuthApi(api));
  unawaited(session.sync()); 

  final persistence = HiveProfilePersistence();
  final settingsController = SettingsController();
  await settingsController.initialized;

  final marketScroller = MarketScrollController();
  final reminder = DailyClaimReminder();

  ProfileController? profileController;

  try {
    await reminder.initialize(
      onTapPayload: (payload) {
        if (payload == Routes.marketRoute) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (profileController?.canClaimDaily() != true) return;
            profileController!.claimDailyReward();

            rootScaffoldMessengerKey.currentState?.showSnackBar(
              const SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text(
                  'Claimed +15 Dices!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );

            const inGameRoutes = {
              Routes.levelPlay,
              Routes.levelHint,
              Routes.levelWon,
              Routes.levelFail,
              Routes.cauldronPlay,
            };
            final shouldOpenMarket = !inGameRoutes.contains(
              router.state.topRoute?.name,
            );

            if (shouldOpenMarket) {
              final ts = DateTime.now().millisecondsSinceEpoch;
              router.go('${Routes.marketRoute}?claim=dice&ts=$ts');
              WidgetsBinding.instance.addPostFrameCallback((_) {
                marketScroller.scrollToDailyReward();
              });
            }
          });
        }
      },
    );
  } catch (e) {
    dev.log('Notification service init failed: $e');
  }

  profileController = ProfileController(
    persistence: persistence,
    onDailyClaim: (nextClaimTime) async {
      if (settingsController.dailyClaimReminderOn.value &&
          await reminder.areNotificationsEnabled()) {
        await reminder.scheduleReminder(nextClaimTime);
      } else {
        await settingsController.setDailyClaimReminderOn(false);
        await reminder.cancelReminder();
      }
    },
  );

  await profileController.load();
  profileController.checkCauldronRegen();
  // profileController.recordCauldronScore(100);

  if (settingsController.dailyClaimReminderOn.value) {
    if (await reminder.areNotificationsEnabled()) {
      await reminder.showCatchUpReminder(profileController);
      await reminder.rescheduleFromProfile(profileController);
    } else {
      await settingsController.setDailyClaimReminderOn(false);
    }
  }

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  RecipeBook.initialize();

  runApp(
    Grimoji(
      profileController: profileController,
      settingsController: settingsController,
      dailyClaimReminder: reminder,
      marketScrollController: marketScroller,
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final launchBox = Hive.box<int>('launch_state');
    final lastLaunchMs = launchBox.get('lastLaunch');
    final lastLaunchHandle = lastLaunchMs != null
        ? DateTime.fromMillisecondsSinceEpoch(lastLaunchMs)
        : null;
    final now = DateTime.now();
    if (lastLaunchHandle != null &&
        now.difference(lastLaunchHandle) < const Duration(seconds: 2)) {
      return;
    }
    await reminder.handleLaunchNotification();
    await launchBox.put('lastLaunch', now.millisecondsSinceEpoch);
  });
}
