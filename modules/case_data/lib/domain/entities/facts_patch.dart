import 'package:equatable/equatable.dart';

/// Патч фактов дела — JSON Merge Patch по RFC 7396.
///
/// Три состояния поля, а не два (D44): значение в [value] — заполнено,
/// `null` — «не знаю», отсутствие ключа — «не заполнял», такое поле патч
/// не трогает. Массивы merge-patch заменяет целиком, поэтому `children`
/// и `submissions` уходят списком полностью.
///
/// Собирает патч тот, кто знает, что менялось (маппер анкеты), — из фактов
/// его построить нельзя: `Facts.toJson` пишет `null` и там, где поля просто
/// не заполняли.
class FactsPatch extends Equatable {
  const FactsPatch(this.value);

  const FactsPatch.empty() : value = const {};

  final Map<String, Object?> value;

  bool get isEmpty => value.isEmpty;

  bool get isNotEmpty => value.isNotEmpty;

  @override
  List<Object?> get props => [value];
}
