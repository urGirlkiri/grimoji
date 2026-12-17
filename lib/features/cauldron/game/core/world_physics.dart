import 'package:flame_forge2d/flame_forge2d.dart';

class WorldPhysics extends Forge2DWorld {
  static const double _fixedStep = 1 / 60;
  static const double _maxStepsPerFrame = 5;

  double _accumulator = 0;

  void resetAccumator() {
    _accumulator = 0;
  }

  @override
  void update(double dt) {
    if (!dt.isFinite || dt < 0) return;

    _accumulator += dt.clamp(0.0, _fixedStep * _maxStepsPerFrame);

    var steps = 0;
    while (_accumulator >= _fixedStep && steps < _maxStepsPerFrame) {
      super.update(_fixedStep);
      _accumulator -= _fixedStep;
      steps++;
    }
  }
}
