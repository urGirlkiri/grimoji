import 'package:flutter/widgets.dart';

Future<void> waitForEndOfFrame({bool skip = false}) async {
  if (skip) return;
  try {
    await WidgetsBinding.instance.endOfFrame.timeout(
      const Duration(milliseconds: 100),
      onTimeout: () {},
    );
  } catch (_) {}
}
