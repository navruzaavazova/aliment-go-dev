import 'package:equatable/equatable.dart';

/// Вид ввода поля дозаполнения — `MissingField.kind`.
enum MissingFieldKind {
  text,
  date,
  number,

  /// Незнакомый вид — экран показывает текстовое поле (D61).
  unknown,
}

/// Поле дозаполнения документа на S9 (`MissingField`, D61). Состав,
/// подписи и группы — данные шаблона клиента 🔒, не ARB и не модели.
class MissingField extends Equatable {
  const MissingField({
    required this.field,
    required this.label,
    required this.isRequired,
    required this.kind,
    required this.isTransient,
    this.hint,
    this.group,
    this.affectsParagraph,
  });

  /// Путь в `facts`, точечная нотация.
  final String field;

  final String label;
  final String? hint;

  /// Без обязательного поля документ не собрать.
  final bool isRequired;

  final MissingFieldKind kind;

  /// Заголовок группы полей на экране; `null` — без группы.
  final String? group;

  /// Только у необязательного: какой абзац выпадет, если оставить пустым.
  final String? affectsParagraph;

  /// Реквизиты взыскателя (`x-pii`): не пишутся в `facts`, уходят только
  /// в `transient_facts` рендера (⏳ Q9).
  final bool isTransient;

  @override
  List<Object?> get props => [
    field,
    label,
    hint,
    isRequired,
    kind,
    group,
    affectsParagraph,
    isTransient,
  ];
}
