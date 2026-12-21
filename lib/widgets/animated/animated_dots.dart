import 'dart:async';

import 'package:material_ui/material_ui.dart';

class AnimatedDots extends StatefulWidget {
  final String base;
  final TextStyle? style;

  static const interval = Duration(milliseconds: 350);

  const AnimatedDots({super.key, required this.base, this.style});

  @override
  State<AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<AnimatedDots> {
  Timer? _timer;
  int _count = 1;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(AnimatedDots.interval, (_) {
      if (mounted) setState(() => _count = _count % 3 + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: widget.base,
        children: [
          for (var i = 0; i < 3; i++)
            TextSpan(
              text: '.',
              style: i < _count
                  ? null
                  : const TextStyle(color: Colors.transparent),
            ),
        ],
      ),
      style: widget.style,
      textAlign: TextAlign.center,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
