double emojiBodyRenderSize({
  required double vsize,
  required double scaleFactor,
  required double tier,
}) {
  final base = vsize * scaleFactor * 1.1;
  if (tier == 1) return base;
  return base * ((1 + 0.07) * (tier - 1));
}
