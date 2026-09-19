extension IntExtension on int {
  /// Байты → мегабайты.
  double get toMb => this / 1024 / 1024;
}
