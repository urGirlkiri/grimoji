import 'dart:math';

import 'package:grimoji/game/mechanics/match3/constants.dart';
import 'package:material_ui/material_ui.dart';

class SwallowTrigger extends StatefulWidget {
  final Widget child;

  const SwallowTrigger({super.key, required this.child});

  @override
  State<SwallowTrigger> createState() => _SwallowTriggerState();
}

class _SwallowTriggerState extends State<SwallowTrigger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: swallowTriggerDuration,
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final eased = Curves.easeInOutQuint.transform(_controller.value);
        final opacity = (1.0 - eased).clamp(0.0, 1.0);
        return Opacity(
          opacity: opacity,
          child: Transform.rotate(
            angle: 4 * 2 * pi * eased,
            child: Transform.scale(scale: 1.0 - eased, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}
