import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_spawner/emoji.dart';
import 'package:grimoji/game/mechanics/cauldron/game/state.dart';

class ScoreTracker {
  final CauldronState gameState;
  final int Function() escapePenalty;
  final Set<EmojiBody> _scoredInside = {};

  ScoreTracker({required this.gameState, required this.escapePenalty});

  void fellInside(EmojiBody emoji) => _scoredInside.add(emoji);

  void fellOutside(EmojiBody emoji) {
    if (_scoredInside.remove(emoji)) {
      gameState.subtractScore(escapePenalty());
    }
  }

  void reset() => _scoredInside.clear();
}
