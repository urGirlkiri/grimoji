import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam_type.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';

class BeamAnimation {
  final double targetX;
  final double targetY;
  final double ufoY;
  final double abductEndY;

  final UFOBeamType beamType;
  final double startTime;

  double _progress = 0.0;
  double _abductProgress = 0.0;
  bool _isComplete = false;

  BeamAnimation({
    required this.targetX,
    required this.targetY,
    required this.ufoY,
    this.abductEndY = 0.0,
    required this.beamType,
    required this.startTime,
  });

  void update(double currentTime) {
    final elapsed = currentTime - startTime;
    final beamSpan =
        ufoBeamDuration.inMilliseconds / ufoFlyDuration.inMilliseconds;
    _progress = (elapsed / beamSpan).clamp(0.0, 1.0);
    if (beamType == UFOBeamType.abduct) {
      final abductSpan =
          ufoAbductDuration.inMilliseconds / ufoFlyDuration.inMilliseconds;
      
      _abductProgress = ((elapsed - beamSpan) / abductSpan).clamp(0.0, 1.0);
      _isComplete = _abductProgress >= 1.0;
   
    } else {
      _isComplete = _progress >= 1.0;
    }
  }

  double get progress => _progress;
  double get abductProgress => _abductProgress;
  bool get isComplete => _isComplete;
}
