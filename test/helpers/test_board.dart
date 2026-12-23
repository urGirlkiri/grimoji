import 'package:grimoji/game/levels/models/game_level.dart';
import 'package:grimoji/game/mechanics/match3/board/manager.dart';
import 'test_level.dart';

class TestBoard {
  static BoardManager create(GameLevel level) {
    final board = BoardManager(level);
    board.initialize();
    return board;
  }

  static BoardManager createDefault() {
    final level = TestLevel.create();
    return create(level);
  }
}
