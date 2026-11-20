import 'package:alimony_core/alimony_core.dart';

/// Текст цитаты инструкции клиента (D82): что видит человек и что уходит
/// в буфер обмена.
typedef PlanQuoteText = ({String display, String copy});

/// Подстановка данных дела в цитату инструкции — чистая функция (D82).
///
/// Плейсхолдер — `{{путь.в.facts|по умолчанию}}`: значение по точечному пути
/// из `Facts` (строка или число, не пустое после обрезки пробелов);
/// значения нет — текст по умолчанию, как у клиента: «(ФИО)» при шаблоне
/// «({{debtor.full_name|ФИО}})». Подставляется на устройстве: в модель
/// цитата не уходит, модель видит только id инструкции.
///
/// В буфер — текст без кавычек-ёлочек; на экране он в «…».
abstract final class PlanQuote {
  static final RegExp _placeholder = RegExp(r'\{\{([^{}|]+)\|([^{}]*)\}\}');

  static PlanQuoteText fill(String template, Facts facts) {
    final json = facts.toJson();
    final filled = template.replaceAllMapped(_placeholder, (match) {
      final path = match.group(1) ?? '';
      final fallback = match.group(2) ?? '';

      return _valueAt(json, path.trim()) ?? fallback;
    });
    final copy = _stripGuillemets(filled.trim());

    return (display: '«$copy»', copy: copy);
  }

  static String? _valueAt(Map<String, dynamic> json, String path) {
    Object? node = json;
    for (final key in path.split('.')) {
      if (node is! Map<String, dynamic>) return null;
      node = node[key];
    }
    final text = switch (node) {
      final String value => value.trim(),
      final num value => '$value',
      _ => '',
    };

    return text.isEmpty ? null : text;
  }

  static String _stripGuillemets(String text) {
    var result = text;
    if (result.startsWith('«')) result = result.substring(1);
    if (result.endsWith('»')) result = result.substring(0, result.length - 1);

    return result;
  }
}
