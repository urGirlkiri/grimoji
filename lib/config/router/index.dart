import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:go_router/go_router.dart';
import 'package:grimoji/config/levels/index.dart';
import 'package:grimoji/config/router/layout/index.dart';
import 'package:grimoji/config/router/routes.dart';
import 'package:grimoji/features/cauldron/game/screen.dart';
import 'package:grimoji/features/cauldron/screen.dart';
import 'package:grimoji/features/grimoire/screen.dart';
import 'package:grimoji/features/level/fail_screen/screen.dart';
import 'package:grimoji/features/level/hint_screen/screen.dart';
import 'package:grimoji/features/level/screen.dart';
import 'package:grimoji/features/level/win_screen/screen.dart';
import 'package:grimoji/features/map/screen.dart';
import 'package:grimoji/features/market/screen.dart';
import 'package:grimoji/features/menu/screen.dart';
import 'package:grimoji/features/settings/screen.dart';
import 'package:grimoji/features/trailer/screen.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:material_ui/material_ui.dart';

final _routerNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final router = GoRouter(
  navigatorKey: _routerNavigatorKey,
  initialLocation: Routes.homeRoute,
  redirect: (BuildContext context, GoRouterState state) {
    final profile = context.readProfile;
    final targetPath = state.matchedLocation;

    // return Routes.homeRoute;

    // return Routes.cauldronPlayRoute;
    return Routes.levelPlayRoute.replaceAll(':level', '10');

    final isDevMode = dotenv.env['MAP_BUILDER_MODE'] == 'true';

    if (targetPath == Routes.homeRoute) {
      if (isDevMode) {
        return Routes.mapRoute;
      }

      if (profile.isFirstTime) {
        return Routes.levelHintRoute.replaceAll(':level', '1');
      }

      if (profile.hasRecentlyPlayedGame()) {
        return Routes.mapRoute;
      }

      return null;
    }

    return null;
  },
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          LayoutScaffold(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.mapRoute,
              name: Routes.map,
              builder: (context, state) => const LevelsMapScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.grimoireRoute,
              name: Routes.grimoire,
              builder: (context, state) => const GrimoireScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.cauldronRoute,
              name: Routes.cauldron,
              builder: (context, state) => const CauldronScreen(),
            ),
          ],
        ),
        // StatefulShellBranch(
        //   routes: [
        //     GoRoute(
        //       path: Routes.covenRoute,
        //       name: Routes.coven,
        //       builder: (context, state) => Scaffold(
        //         body: Stack(
        //           children: [
        //             Positioned.fill(
        //               child: Image.asset(
        //                 'assets/images/emo_2.png',
        //                 fit: BoxFit.cover,
        //               ),
        //             ),
        //             Center(
        //               child: Text(
        //                 "Coming Soon",
        //                 style: context.theme.textTheme.bodyLarge,
        //               ),
        //             ),
        //           ],
        //         ),
        //       ),
        //     ),
        //   ],
        // ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.marketRoute,
              name: Routes.market,
              builder: (context, state) => const MarketScreen(),
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.homeRoute,
      name: Routes.home,
      builder: (context, state) => const MenuScreen(),
    ),

    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.settingsRoute,
      name: Routes.settings,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        fullscreenDialog: true,

        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 350),

        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.7, curve: Curves.easeInOutCubic),
            ),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.6, end: 1.0).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOutCubic,
                ),
              ),
              child: child,
            ),
          );
        },
        child: const SettingsScreen(),
      ),
    ),

    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.levelHintRoute,
      name: Routes.levelHint,
      builder: (context, state) {
        final level = int.parse(state.pathParameters['level']!);
        final extra = state.extra as Map<String, dynamic>?;
        final boosters = (extra?['startingBoosters'] as List<dynamic>? ?? [])
            .cast<String>();
        final isTrailer = extra?['isTrailer'] == true;
        return LevelHintScreen(
          level: level,
          startingBoosters: boosters,
          isTrailer: isTrailer,
        );
      },
    ),

    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.levelPlayRoute,
      name: Routes.levelPlay,
      builder: (context, state) {
        final levelNumber = int.parse(state.pathParameters['level']!);
        final level = gameLevels.firstWhere(
          (e) => e.number == levelNumber,
          orElse: () => throw Exception('Level not found: $levelNumber'),
        );
        final extra = state.extra as Map<String, dynamic>?;
        final boosters = (extra?['startingBoosters'] as List<dynamic>? ?? [])
            .cast<String>();
        final isTrailer = extra?['isTrailer'] == true;
        return LevelScreen(
          level: level,
          startingBoosters: boosters,
          isTrailer: isTrailer,
        );
      },
    ),

    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.levelWonRoute,
      name: Routes.levelWon,
      builder: (context, state) {
        final map = state.extra as Map<String, dynamic>?;
        final stars = map?['stars'] as int;
        final crimsonStars = map?['crimsonStars'] as int? ?? 0;
        final level = map?['level'] as int;

        return WinGameScreen(
          stars: stars,
          level: level,
          crimsonStars: crimsonStars,
        );
      },
    ),

    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.levelFailRoute,
      name: Routes.levelFail,
      builder: (context, state) {
        final level = int.parse(state.pathParameters['level']!);
        return LevelFailScreen(level: level);
      },
    ),
    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.cauldronPlayRoute,
      name: Routes.cauldronPlay,
      builder: (context, state) {
        return const CauldronPlayScreen();
      },
    ),
    GoRoute(
      parentNavigatorKey: _routerNavigatorKey,
      path: Routes.trailerRoute,
      name: Routes.trailer,
      builder: (context, state) => const TrailerScreen(),
    ),
  ],
);
