import 'package:meta/meta.dart';

/// Обёртка для значения generic-типа, в т.ч. `null`
/// (например, чтобы отличить «не передано» от «передано null» в copyWith).
@immutable
class ValueWrapper<T> {
  const ValueWrapper(this.value);

  final T? value;

  @override
  bool operator ==(Object other) =>
      other is ValueWrapper<T> && value == other.value;

  @override
  int get hashCode => Object.hash(T, value);
}
