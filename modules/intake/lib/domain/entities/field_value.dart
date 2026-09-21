import 'package:equatable/equatable.dart';

/// Поле анкеты с тремя состояниями — ровно теми, что есть у фактов (D44):
/// не заполнено, «не знаю», заполнено.
///
/// Нужен только необязательным полям со ссылкой «Не знаю» (фактический адрес
/// должника, дата его рождения, начальник ОСП): у обязательных «не знаю»
/// нет, и они остаются обычными `String?`.
///
/// В патч поле уходит по своему состоянию: [FieldFilled] — значением,
/// [FieldUnknown] — `null`, [FieldEmpty] — не уходит вовсе.
sealed class FieldValue<T extends Object> extends Equatable {
  const FieldValue();

  /// Значение или `null` — для показа и для сборки патча.
  T? get valueOrNull => switch (this) {
    FieldFilled<T>(:final value) => value,
    _ => null,
  };

  bool get isEmpty => this is FieldEmpty<T>;

  bool get isUnknown => this is FieldUnknown<T>;

  @override
  List<Object?> get props => [valueOrNull, isEmpty, isUnknown];
}

/// Человек до поля не дошёл. В патч не попадает.
final class FieldEmpty<T extends Object> extends FieldValue<T> {
  const FieldEmpty();
}

/// Человек нажал «Не знаю». В патч уходит `null` — модель может спросить.
final class FieldUnknown<T extends Object> extends FieldValue<T> {
  const FieldUnknown();
}

/// Поле заполнено.
final class FieldFilled<T extends Object> extends FieldValue<T> {
  const FieldFilled(this.value);

  final T value;
}
