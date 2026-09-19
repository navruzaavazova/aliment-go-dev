extension NumExtension on num {
  /// `12.0` → `12`, `12.5` → `12.50`.
  String removeDecimalZero() =>
      toStringAsFixed(truncateToDouble() == this ? 0 : 2);
}
