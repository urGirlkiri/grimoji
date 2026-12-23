import 'package:flame/components.dart';
import 'package:flame_forge2d/forge2d_game.dart';
import 'package:grimoji/game/audio/audio_controller.dart';
import 'package:grimoji/game/audio/sounds/sfx.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_spawner/emoji.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/merge_manager/emoji_merge.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/merge_manager/merge_burst/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/score_tracker/popup.dart';
import 'package:grimoji/game/mechanics/cauldron/game/state.dart';

class MergeManager extends Component with HasGameReference<Forge2DGame> {
  static const int escapePenaltyPerMerge = 10;

  final CauldronState gameState;
  final AudioController audio;

  ({EmojiBody first, EmojiBody second, EmojiMerge merge})? _pending;

  double _elapsed = 0;
  int _count = 0;

  int get count => _count;
  int get escapePenalty => _count * escapePenaltyPerMerge;

  MergeManager({required this.gameState, required this.audio});

  void request(EmojiBody first, EmojiBody second, EmojiMerge merge) {
    if (gameState.isGameOver ||
        _pending != null ||
        first.isMerging ||
        second.isMerging ||
        first.isDisposed ||
        second.isDisposed ||
        !first.isMounted ||
        !second.isMounted) {
      return;
    }

    _pending = (first: first, second: second, merge: merge);
    _elapsed = 0;

    var direction = second.body.position - first.body.position;
    if (direction.length2 < 0.0001) direction = Vector2(0, -1);

    first.setMergeDirection(direction);
    second.setMergeDirection(first.body.position - second.body.position);
  }

  void reset() {
    _pending = null;
    _elapsed = 0;
    _count = 0;
  }

  @override
  void update(double dt) {
    final pending = _pending;
    if (pending == null) return;

    if (pending.first.isDisposed ||
        pending.second.isDisposed ||
        !pending.first.isMounted ||
        !pending.second.isMounted) {
      _pending = null;
      return;
    }

    _elapsed += dt;
    if (_elapsed < EmojiBody.mergeDuration) return;

    final midpoint =
        (pending.first.body.position + pending.second.body.position) * 0.5;

    game.world.add(
      EmojiBody(
        initialPosition: midpoint,
        emoji: pending.merge.result,
        scaleFactor: pending.merge.sizeScale,
      ),
    );

    game.world.add(MergeBurst(position: midpoint, color: pending.merge.accent));

    game.world.add(
      ScorePopup(
        position: midpoint,
        text: '+${pending.merge.points}',
        color: pending.merge.accent,
      ),
    );

    audio.playSfx(Sfx.merge);

    pending.first.removeFromParent();
    pending.second.removeFromParent();

    _pending = null;
    _elapsed = 0;
    _count++;

    gameState.addScore(pending.merge.points);
  }
}
