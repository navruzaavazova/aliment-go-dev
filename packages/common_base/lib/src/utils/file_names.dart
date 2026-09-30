/// Имена файлов, которые приходят извне (бэкенд, каталог), — к виду, безопасному
/// для файловой системы (AG-0017).
abstract final class FileNames {
  /// Имя, если после санации не осталось ничего.
  static const String fallback = 'file';

  static final RegExp _forbidden = RegExp(r'[\\/:*?"<>|\x00-\x1F\x7F]');
  static final RegExp _spaces = RegExp(r'\s+');

  /// Точки и пробелы по краям: `..` — родительский каталог, `.x` — скрытый
  /// файл, хвостовые точки Windows отбрасывает сама.
  static final RegExp _edges = RegExp(r'^[.\s]+|[.\s]+$');

  /// Одно имя файла без пути: разделители (`/`, `\`), символы, запрещённые
  /// в Windows, macOS и Android, и управляющие — в пробел; пробелы схлопнуты;
  /// точки и пробелы по краям сняты. Так `../../x.docx` не выйдет из каталога,
  /// а `..` не станет ссылкой на родителя. Пусто — [fallback].
  static String sanitize(String name) {
    final safe = name
        .replaceAll(_forbidden, ' ')
        .replaceAll(_spaces, ' ')
        .replaceAll(_edges, '');

    return safe.isEmpty ? fallback : safe;
  }
}
