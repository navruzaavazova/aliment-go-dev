import 'dart:math';

extension ListExtension<T> on List<T> {
  /// Диапазон `[start, end)`, обрезанный по длине списка.
  List<T> getRangeOrMin(int start, int end) =>
      getRange(start, min(length, end)).toList();
}
