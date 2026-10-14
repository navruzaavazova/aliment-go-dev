import 'package:equatable/equatable.dart';

/// Вид ввода поля дозаполнения — `MissingField.kind`.
enum MissingFieldKind {
  text,

  /// Многострочный текст со счётчиком — «Новые обстоятельства о должнике»
  /// (D65).
  multiline,
  date,
  number,

  /// Незнакомый вид — экран показывает текстовое поле (D61).
  unknown,
}

/// Плашка над группой поля на S9 — `MissingField.notice` (D65).
enum MissingFieldNotice {
  /// Инструкция клиента, где взять адрес и руководителя ГУФССП,
  /// с «Открыть сайт» — жалоба 2-го уровня, заявление о служебной проверке.
  ufsspInstruction,

  /// «Попадёт только в этот документ» — поля, которые не пишутся
  /// в `facts`: новые обстоятельства о должнике.
  documentOnly,

  /// Незнакомое значение — без плашки.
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
    this.maxLength,
    this.notice,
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

  /// Реквизиты взыскателя (`x-pii`) и новые обстоятельства (D65):
  /// не пишутся в `facts`, уходят только в `transient_facts` рендера (⏳ Q9).
  final bool isTransient;

  /// Предел длины текста у `text` и `multiline`; `null` — без предела.
  final int? maxLength;

  /// Плашка над группой поля; ставит первое поле группы с `notice`.
  final MissingFieldNotice? notice;

  /// Новые обстоятельства (D65): плашка «Попадёт только в этот документ»
  /// вместо плашки реквизитов взыскателя.
  bool get isDocumentOnly => notice == MissingFieldNotice.documentOnly;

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
    maxLength,
    notice,
  ];
}
