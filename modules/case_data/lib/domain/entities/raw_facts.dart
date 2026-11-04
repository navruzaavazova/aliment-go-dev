import 'package:equatable/equatable.dart';

/// `facts` дела как пришли с сервера — JSON без разбора.
///
/// `Facts` ядра держит только поля анкеты и теряет остальное (`facts.blocks`,
/// часть `liability`, `debtor_profile`). S7 блока проверяет, отвечен ли
/// вопрос, по пути `Question.field` — для этого и нужен сырой JSON (D74).
///
/// **ПДн:** в фактах реквизиты взыскателя и должника — в логи не пишется.
class RawFacts extends Equatable {
  const RawFacts(this._json);

  static const RawFacts empty = RawFacts({});

  final Map<String, Object?> _json;

  /// Значение по точечному пути (`debtor_profile.wanted`):
  /// [FactPresent] — ключ есть (значение может быть `null` — «не знаю»,
  /// D44), [FactAbsent] — ключа нет: не заполняли.
  FactLookup at(String path) {
    Object? node = _json;
    for (final key in path.split('.')) {
      if (node is! Map<String, Object?> || !node.containsKey(key)) {
        return const FactAbsent();
      }
      node = node[key];
    }

    return FactPresent(node);
  }

  @override
  List<Object?> get props => [_json];
}

/// Итог [RawFacts.at].
sealed class FactLookup {
  const FactLookup();
}

/// Ключ есть, [value] — как в JSON.
class FactPresent extends FactLookup {
  const FactPresent(this.value);

  final Object? value;
}

/// Ключа нет.
class FactAbsent extends FactLookup {
  const FactAbsent();
}
