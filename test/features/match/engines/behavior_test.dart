import 'package:flutter_test/flutter_test.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/levels/chapters/chapter_1.dart';
import 'package:grimoji/game/levels/models/game_level.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/action_type.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior.dart';
import 'package:grimoji/game/mechanics/alchemy/behaviors/models/behavior_action.dart';
import 'package:grimoji/game/mechanics/alchemy/reactions/models/reaction.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'package:grimoji/game/mechanics/match3/engines/behavior.dart';
import 'package:grimoji/game/mechanics/match3/models/coordinate.dart';
import 'package:grimoji/game/mechanics/match3/models/tile.dart';

class SpyBehavior extends EmojiBehavior {
  bool matchedCalled = false;
  bool blastCalled = false;
  bool swipedCalled = false;

  List<BehaviorAction> turnEndActionsToReturn = [];
  List<BehaviorAction> swipedActionsToReturn = [];

  @override
  List<BehaviorAction> onTurnEnd(int x, int y) {
    return turnEndActionsToReturn;
  }

  @override
  List<BehaviorAction> onMatched(int x, int y) {
    matchedCalled = true;
    return [];
  }

  @override
  List<BehaviorAction> onBlastNearby(int x, int y, ReactionType reactionType) {
    blastCalled = true;
    return [];
  }

  @override
  List<BehaviorAction> onSwipedWith(int x, int y, GameEmoji targetEmoji) {
    swipedCalled = true;
    return swipedActionsToReturn;
  }
}

void main() {
  group('BehaviorEngine Tests', () {
    late BoardManager boardManager;
    late BehaviorEngine behaviorEngine;
    late SpyBehavior spyBehavior;

    setUp(() {
      final testLevel = GameLevel(
        number: 1,
        timeLimit: 60,
        targetEmoji: Emojis.ocean,
        targetAmount: 1,
        availableEmojis: [Emojis.rock, Emojis.bug, Emojis.alien],
      );

      boardManager = BoardManager(testLevel);
      boardManager.initialize();

      spyBehavior = SpyBehavior();

      behaviorEngine = BehaviorEngine(
        level: chapter1Levels.first,
        boardManager: boardManager,
        getBehavior: (emoji) {
          if (emoji == Emojis.bug) {
            return spyBehavior;
          }
          return null;
        },
      );
    });

    test(
      'initializeBehavior should assign behavior if it exists, and do nothing if null',
      () {
        final bugTile = Tile(
          coordinate: TileCoordinate(row: 0, col: 0),
          emoji: Emojis.bug,
        );
        final rockTile = Tile(
          coordinate: TileCoordinate(row: 0, col: 1),
          emoji: Emojis.rock,
        );

        behaviorEngine.initializeBehavior(bugTile);
        behaviorEngine.initializeBehavior(rockTile);

        expect(
          bugTile.behavior,
          isNotNull,
          reason: 'Bug should get the SpyBehavior assigned',
        );
        expect(
          rockTile.behavior,
          isNull,
          reason: 'Rock should have no behavior',
        );
      },
    );

    group('Event Triggers', () {
      test(
        'processMatchedBehavior safely handles tiles with and without behaviors',
        () {
          final bugTile = Tile(
            coordinate: TileCoordinate(row: 0, col: 0),
            emoji: Emojis.bug,
          );
          behaviorEngine.initializeBehavior(bugTile);

          behaviorEngine.processMatchedBehavior(bugTile, 0, 0);
          expect(
            spyBehavior.matchedCalled,
            isTrue,
            reason: 'Engine should trigger onMatched',
          );

          final rockTile = Tile(
            coordinate: TileCoordinate(row: 0, col: 0),
            emoji: Emojis.rock,
          );
          expect(
            () => behaviorEngine.processMatchedBehavior(rockTile, 0, 0),
            returnsNormally,
            reason: 'Engine should safely ignore tiles without behaviors',
          );
        },
      );

      test(
        'processBlastBehavior safely handles tiles with and without behaviors',
        () {
          final bugTile = Tile(
            coordinate: TileCoordinate(row: 0, col: 0),
            emoji: Emojis.bug,
          );
          behaviorEngine.initializeBehavior(bugTile);

          behaviorEngine.processBlastBehavior(
            bugTile,
            0,
            0,
            ReactionType.explosive,
          );
          expect(
            spyBehavior.blastCalled,
            isTrue,
            reason: 'Engine should trigger onBlastNearby',
          );

          final rockTile = Tile(
            coordinate: TileCoordinate(row: 0, col: 0),
            emoji: Emojis.rock,
          );
          expect(
            () => behaviorEngine.processBlastBehavior(
              rockTile,
              0,
              0,
              ReactionType.explosive,
            ),
            returnsNormally,
            reason: 'Engine should safely ignore tiles without behaviors',
          );
        },
      );

      test('executeBehaviorActions uses action.x/y when provided', () {
        behaviorEngine.executeBehaviorActions(
          [const BehaviorAction(type: ActionType.clearRow, x: 3, y: 2)],
          0,
          0,
        );

        expect(
          boardManager.gridTiles[3][2].isLineClearTrigger,
          isTrue,
          reason: 'Action coordinates should override the center',
        );
        for (int c = 0; c < BoardManager.cols; c++) {
          if (c == 2) continue;
          expect(
            boardManager.gridTiles[3][c].isLineClearTarget,
            isTrue,
            reason: 'Other tiles in the action row should be marked as targets',
          );
        }
        expect(
          boardManager.gridTiles[0][0].isLineClearTrigger,
          isFalse,
          reason: 'Center coordinates should not be used',
        );
      });

      test(
        'executeBehaviorActions allows row and column clears in the same row',
        () {
          behaviorEngine.executeBehaviorActions(
            [
              const BehaviorAction(type: ActionType.clearRow, x: 2, y: 3),
              const BehaviorAction(type: ActionType.clearCol, x: 2, y: 2),
            ],
            0,
            0,
          );

          expect(
            boardManager.gridTiles[2][3].isLineClearTrigger,
            isTrue,
            reason: 'Horizontal clear trigger should be set',
          );
          expect(
            boardManager.gridTiles[2][2].isLineClearTrigger,
            isTrue,
            reason: 'Vertical clear trigger should be set',
          );
          for (int c = 0; c < BoardManager.cols; c++) {
            if (c == 3) continue;
            expect(
              boardManager.gridTiles[2][c].isLineClearTarget,
              isTrue,
              reason: 'Row 2 should be marked as targets',
            );
          }
          for (int r = 0; r < BoardManager.rows; r++) {
            if (r == 2) continue;
            expect(
              boardManager.gridTiles[r][2].isLineClearTarget,
              isTrue,
              reason: 'Column 2 should be marked as targets',
            );
          }
        },
      );

      test(
        'processSwipedWithBehavior returns actions if behavior exists, else empty list',
        () {
          final bugTile = Tile(
            coordinate: TileCoordinate(row: 0, col: 0),
            emoji: Emojis.bug,
          );
          behaviorEngine.initializeBehavior(bugTile);

          spyBehavior.swipedActionsToReturn = [
            const BehaviorAction(type: ActionType.doNothing, x: 0, y: 0),
          ];

          final actions = behaviorEngine.processSwipedWithBehavior(
            bugTile,
            0,
            0,
            Emojis.fire,
          );
          expect(
            spyBehavior.swipedCalled,
            isTrue,
            reason: 'Engine should trigger onSwipedWith',
          );
          expect(
            actions.length,
            1,
            reason: 'Should return the actions provided by the behavior',
          );
          expect(
            actions.first.type,
            ActionType.doNothing,
            reason:
                'Returned action should be the one defined in the SpyBehavior',
          );

          final rockTile = Tile(
            coordinate: TileCoordinate(row: 0, col: 0),
            emoji: Emojis.rock,
          );
          final noActions = behaviorEngine.processSwipedWithBehavior(
            rockTile,
            0,
            0,
            Emojis.fire,
          );
          expect(
            noActions,
            isEmpty,
            reason: 'Normal tiles should return an empty action list',
          );
        },
      );
    });

    group('Action Execution Logic', () {
      test(
        'ActionType.placeEmoji should clone the emoji into an adjacent empty tile',
        () {
          const emptyEmoji = GameEmoji(
            'svg/empty.svg',
            'lottie/empty.json',
            '',
            [],
          );
          boardManager.gridTiles[1][1].emoji = Emojis.bug;
          behaviorEngine.initializeBehavior(boardManager.gridTiles[1][1]);

          boardManager.gridTiles[0][1].emoji = emptyEmoji;
          boardManager.gridTiles[2][1].emoji = emptyEmoji;
          boardManager.gridTiles[1][0].emoji = emptyEmoji;
          boardManager.gridTiles[1][2].emoji = emptyEmoji;

          spyBehavior.turnEndActionsToReturn = [
            BehaviorAction(
              type: ActionType.placeEmoji,
              x: 1,
              y: 1,
              emoji: Emojis.bug,
            ),
          ];

          behaviorEngine.processTurnEndBehaviors();

          final neighbors = [
            boardManager.gridTiles[0][1].emoji,
            boardManager.gridTiles[2][1].emoji,
            boardManager.gridTiles[1][0].emoji,
            boardManager.gridTiles[1][2].emoji,
          ];
          expect(
            neighbors.contains(Emojis.bug),
            isTrue,
            reason: 'Engine should place a new Bug',
          );
        },
      );

      test(
        'ActionType.reactEmoji should overwrite a filled neighbor and clear its behavior',
        () {
          boardManager.gridTiles[1][1].emoji = Emojis.bug;

          boardManager.gridTiles[0][1].emoji = Emojis.rock;
          boardManager.gridTiles[2][1].emoji = Emojis.rock;
          boardManager.gridTiles[1][0].emoji = Emojis.rock;
          boardManager.gridTiles[1][2].emoji = Emojis.rock;

          boardManager.gridTiles[0][1].behavior = SpyBehavior();

          final transmuteAction = [
            BehaviorAction(
              type: ActionType.reactEmoji,
              x: 1,
              y: 1,
              emoji: Emojis.cloud,
            ),
          ];
          behaviorEngine.executeBehaviorActions(transmuteAction, 1, 1);

          final neighbors = [
            boardManager.gridTiles[0][1],
            boardManager.gridTiles[2][1],
            boardManager.gridTiles[1][0],
            boardManager.gridTiles[1][2],
          ];

          final transmutedTiles = neighbors
              .where((n) => n.emoji == Emojis.cloud)
              .toList();
          expect(
            transmutedTiles.length,
            1,
            reason: 'One of the neighbor rocks should have become a Cloud',
          );
          expect(
            transmutedTiles.first.behavior,
            isNull,
            reason: 'The transmuted tile must have its behavior wiped',
          );
        },
      );

      test(
        'ActionType.consumeRandomType should never pick the trigger tile\'s own type',
        () {
          for (int r = 0; r < BoardManager.rows; r++) {
            for (int c = 0; c < BoardManager.cols; c++) {
              boardManager.gridTiles[r][c].emoji = Emojis.hole;
            }
          }

          behaviorEngine.executeBehaviorActions(
            [const BehaviorAction(type: ActionType.consumeRandomType)],
            2,
            2,
          );

          expect(
            boardManager.gridTiles[2][2].isSwallowTrigger,
            isTrue,
            reason: 'Tapped hole should be the swallow trigger',
          );
          for (int r = 0; r < BoardManager.rows; r++) {
            for (int c = 0; c < BoardManager.cols; c++) {
              if (r == 2 && c == 2) continue;
              expect(
                boardManager.gridTiles[r][c].isSwallowTarget,
                isFalse,
                reason:
                    'Other holes must never be swallowed by a tap; that requires a hole+hole swipe',
              );
            }
          }
        },
      );

      test('Should safely handle ActionType.doNothing', () {
        final actions = [
          const BehaviorAction(type: ActionType.doNothing, x: 0, y: 0),
        ];
        expect(
          () => behaviorEngine.executeBehaviorActions(actions, 0, 0),
          returnsNormally,
          reason: 'Engine should safely ignore doNothing actions without error',
        );
      });

      test(
        'Should safely ignore invalid actions (null emojis or no available targets)',
        () {
          final nullEmojiAction = [
            const BehaviorAction(
              type: ActionType.placeEmoji,
              x: 1,
              y: 1,
              emoji: null,
            ),
          ];
          expect(
            () => behaviorEngine.executeBehaviorActions(nullEmojiAction, 1, 1),
            returnsNormally,
            reason:
                'Engine should safely ignore actions with null emojis without error',
          );

          final placeAction = [
            BehaviorAction(
              type: ActionType.placeEmoji,
              x: 1,
              y: 1,
              emoji: Emojis.bug,
            ),
          ];
          expect(
            () => behaviorEngine.executeBehaviorActions(placeAction, 1, 1),
            returnsNormally,
            reason:
                'Engine should safely execute valid placeEmoji actions without error',
          );

          const emptyEmoji = GameEmoji(
            'svg/empty.svg',
            'lottie/empty.json',
            '',
            [],
          );
          for (int r = 0; r < BoardManager.rows; r++) {
            for (int c = 0; c < BoardManager.cols; c++) {
              boardManager.gridTiles[r][c].emoji = emptyEmoji;
            }
          }
          final transmuteAction = [
            BehaviorAction(
              type: ActionType.reactEmoji,
              x: 1,
              y: 1,
              emoji: Emojis.cloud,
            ),
          ];
          expect(
            () => behaviorEngine.executeBehaviorActions(transmuteAction, 1, 1),
            returnsNormally,
            reason:
                'Engine should safely ignore transmute actions with no available targets without error',
          );
        },
      );
    });
  });
}
