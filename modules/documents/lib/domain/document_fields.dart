import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/utils.dart';
import 'package:documents/domain/entities/field_problem.dart';

/// Проверка и подготовка полей S9 (D61). На клиенте — только пустота
/// обязательных и формат по виду ввода; смысл проверяет бэкенд (`422`).
///
/// Ввод — сырой текст поля по пути `field`. Значение для `facts`: дата —
/// ISO `yyyy-MM-dd`, число — целое, остальное — строка без пробелов
/// по краям. Пустое необязательное поле не уходит вовсе: абзац выпадает.
/// Текст длиннее `max_length` — ошибка формата: поле режет ввод само,
/// это страховка от текста, поставленного в обход форматтера (D65).
abstract final class DocumentFields {
  static final RegExp _digits = RegExp(r'^\d+$');

  /// Проблема поля или `null`, если годится.
  static FieldProblem? check(MissingField field, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return field.isRequired ? const FieldEmpty() : null;
    if (_isTooLong(field, trimmed)) return const FieldBadFormat();

    return _parse(field.kind, trimmed) == null ? const FieldBadFormat() : null;
  }

  /// Длина — в кодовых точках, как `maxLength` в JSON Schema контракта
  /// и `CodePointLengthFormatter` у поля: ввод и проверка считают одинаково.
  static bool _isTooLong(MissingField field, String text) {
    final maxLength = field.maxLength;

    return maxLength != null && text.runes.length > maxLength;
  }

  /// Все обязательные поля чем-то заполнены — «Сформировать» включена.
  /// Формат проверяется по нажатию.
  static bool hasAllRequired(
    List<MissingField> fields,
    Map<String, String> texts,
  ) => fields.every(
    (field) =>
        !field.isRequired || (texts[field.field] ?? '').trim().isNotEmpty,
  );

  /// Значения заполненных полей для отправки: обычные — в `facts`
  /// ([transient] = `false`), реквизиты — в `transient_facts`. Поле с
  /// проблемой формата не попадает — сборка до него не доходит.
  static Map<String, Object> values(
    List<MissingField> fields,
    Map<String, String> texts, {
    required bool transient,
  }) => {
    for (final field in fields)
      if (field.isTransient == transient)
        field.field: ?_parse(field.kind, (texts[field.field] ?? '').trim()),
  };

  /// Что изменилось с прошлой удачной записи [sent]: только это уходит
  /// в `PATCH facts`.
  static Map<String, Object> diff(
    Map<String, Object> values,
    Map<String, Object> sent,
  ) => {
    for (final MapEntry(:key, :value) in values.entries)
      if (sent[key] != value) key: value,
  };

  static Object? _parse(MissingFieldKind kind, String text) {
    if (text.isEmpty) return null;

    return switch (kind) {
      MissingFieldKind.date => switch (DateInput.parse(text)) {
        DateInputValid(:final value) => DateOnlyJson.formatDate(value),
        _ => null,
      },
      MissingFieldKind.number =>
        _digits.hasMatch(text) ? int.tryParse(text) : null,
      MissingFieldKind.text ||
      MissingFieldKind.multiline ||
      MissingFieldKind.unknown => text,
    };
  }
}
