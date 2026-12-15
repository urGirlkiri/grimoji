import 'package:flutter/widgets.dart';

Future<void> waitForEndOfFrame() async {
  try {
    await WidgetsBinding.instance.endOfFrame.timeout(
      const Duration(milliseconds: 100),
      onTimeout: () {},
    );
  } catch (_) {}
}
