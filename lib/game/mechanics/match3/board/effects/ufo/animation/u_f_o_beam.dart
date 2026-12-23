import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam.dart';
import 'package:grimoji/game/mechanics/match3/board/effects/ufo/models/beam_type.dart';
import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:material_ui/material_ui.dart';

class UFOBeam extends StatefulWidget {
  const UFOBeam({
    super.key,
    required this.beam,
    required this.tileWidth,
    required this.tileHeight,
  });

  final BeamAnimation beam;
  final double tileWidth;
  final double tileHeight;

  @override
  State<UFOBeam> createState() => _UFOBeamState();
}

class _UFOBeamState extends State<UFOBeam> with SingleTickerProviderStateMixin {
  late final AnimationController _carryController;

  @override
  void initState() {
    super.initState();
    _carryController = AnimationController(
      vsync: this,
      duration: ufoAbductDuration,
    );
    
    if (widget.beam.beamType == UFOBeamType.abduct) {
      Future.delayed(ufoBeamDuration, () {
        if (mounted) _carryController.forward();
      });
    }
  }

  @override
  void dispose() {
    _carryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final beam = widget.beam;
    final beamColor = beam.beamType == UFOBeamType.abduct
        ? abductBeamColor
        : explosiveBeamColor;

    return AnimatedBuilder(
      animation: _carryController,
      builder: (context, child) {
        final p = beam.progress;
        final abductP = _carryController.value;
        final eased = Curves.easeIn.transform(abductP);
      
        final bottomY = beam.beamType == UFOBeamType.abduct
            ? beam.targetY + (beam.abductEndY - beam.targetY) * eased
            : beam.targetY;
     
        final exactBeamHeight = bottomY - beam.ufoY - 25;
        final opacity = beam.beamType == UFOBeamType.abduct
            ? (abductP < 0.7
                  ? 1.0
                  : (1.0 - ((abductP - 0.7) / 0.3)).clamp(0.0, 1.0))
            : (p < 0.5 ? 1.0 : (1.0 - ((p - 0.5) * 2)).clamp(0.0, 1.0));

        return Positioned(
          left: beam.targetX - (widget.tileWidth * 0.005),
          top: beam.ufoY + (widget.tileHeight *( context.isLargeScreen ? 1.5 : 0.75)),
          width: widget.tileWidth * 0.5,
          height: exactBeamHeight < 0 ? 0 : exactBeamHeight,
          child: Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: p < 0.5 ? (p * 2) : 1.0,
              child: Opacity(
                opacity: opacity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        beamColor.withValues(alpha: 0.8),
                        beamColor.withValues(alpha: 0.2),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
