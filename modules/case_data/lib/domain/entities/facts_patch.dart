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

  /// Патч из значений по точечным путям (`debtor_profile.employer_name`) —
  /// поля дозаполнения S9 (D61): `{'a.b': 1, 'a.c': 2}` →
  /// `{'a': {'b': 1, 'c': 2}}`. Путь, который сам лежит внутри другого
  /// пути из [values], перекрывает его значение объектом: у шаблона так не
  /// бывает, а сломанный объект хуже потерянного скаляра.
  factory FactsPatch.fromPaths(Map<String, Object?> values) {
    final root = <String, Object?>{};

    for (final MapEntry(key: path, :value) in values.entries) {
      final segments = path.split('.');
      var node = root;
      for (final segment in segments.take(segments.length - 1)) {
        final child = node[segment];
        if (child is Map<String, Object?>) {
          node = child;
        } else {
          final created = <String, Object?>{};
          node[segment] = created;
          node = created;
        }
      }
      final last = segments.last;
      if (node[last] is! Map<String, Object?>) node[last] = value;
    }

    return FactsPatch(root);
  }

  final Map<String, Object?> value;

  bool get isEmpty => value.isEmpty;

  bool get isNotEmpty => value.isNotEmpty;

  @override
  List<Object?> get props => [value];
}
