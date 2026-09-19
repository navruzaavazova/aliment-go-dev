import 'dart:io';

/// Проверка правила кита: экраны не задают цвет и шрифт напрямую (D40).
/// Часть `melos run analyze`.
///
/// Голые Material-компоненты ([banMaterialWidgets]) тоже запрещены: у кита
/// на каждый свой виджет. Запрет включён в AG-0006 — с первыми экранами
/// по дизайну (D40).
///
/// Запуск: `fvm dart tool/check_ui_kit.dart [каталог с кодом]...`. Без аргументов
/// проверяет `lib` приложения, `lib` каждого модуля и `lib` каждого пакета,
/// кроме самого кита и дебаг-инструментов: виджеты есть и в `common_base`
/// (`DiScopeWidget`, `UiCommandsConsumer`), правило действует и на них.
///
/// Почему свой скрипт, а не правило анализатора: `dart_code_linter` умеет
/// запрещать импорты, а не конструкторы, и ни `Color(0x…)`, ни `TextStyle(fontSize:)`
/// ему не поймать. Писать свой плагин анализатора ради четырёх шаблонов дороже,
/// чем 200 строк без зависимостей.
///
/// Осознанные ограничения: скрипт читает текст, а не AST. Цвет, собранный
/// через переменную (`final c = someColor; Container(color: c)`), он не увидит —
/// это ловится на ревью. Зато он не требует резолва пакетов и работает
/// за доли секунды.
///
/// Подавление — построчно: `// alg-ignore: причина` на самой строке или строкой
/// выше. Без причины подавление не работает.
const List<String> _searchRoots = <String>['lib', 'modules', 'packages'];

/// Запрет голых Material-виджетов ([_bannedWidgets]). Включён в AG-0006
/// с первыми экранами по дизайну (D40); выключатель остался ради тестов
/// скрипта и на случай экрана, которому кит ещё не готов, — тогда точечно
/// `// alg-ignore: причина`, а не выключение.
const bool banMaterialWidgets = true;

/// Кит сам определяет цвета и шрифты, дебаг-инструменты живут на своей палитре
/// и не должны ломаться вместе с китом.
const List<String> _excludedPaths = <String>[
  'modules/ui_kit/',
  'modules/debug_service/',
];

/// Голый Material вместо виджета кита. У каждого пункта в ките есть замена,
/// поэтому список закрытый: понадобился новый — сначала он появляется в ките.
const List<String> _bannedWidgets = <String>[
  'ElevatedButton',
  'FilledButton',
  'OutlinedButton',
  'TextButton',
  'IconButton',
  'TextField',
  'TextFormField',
  'Chip',
  'FilterChip',
  'ChoiceChip',
  'ActionChip',
  'Switch',
  'Checkbox',
  'Radio',
  'Slider',
  'RangeSlider',
  'AppBar',
  'SliverAppBar',
  'NavigationBar',
  'BottomNavigationBar',
  'TabBar',
  'SnackBar',
  'Card',
  'ListTile',
  'Divider',
  'CircularProgressIndicator',
  'LinearProgressIndicator',
];

final RegExp _colorConstructor = RegExp(
  r'\bColor\s*(?:\.\s*(?:from|fromARGB|fromRGBO)\s*)?\(',
);
final RegExp _materialPalette = RegExp(r'\bColors\s*\.');
final RegExp _textStyleConstructor = RegExp(r'\bTextStyle\s*\(');

/// `AlgTypography.row.copyWith(fontSize: 20)` и `.apply(fontSizeFactor: …)` —
/// самый вероятный обход правила: стиль кита формально взят, а шрифт задан
/// руками. Цвет через `copyWith(color: …)` разрешён.
final RegExp _styleOverride = RegExp(r'\.\s*(?:copyWith|apply)\s*\(');
final RegExp _fontArguments = RegExp(
  r'\b(?:fontSize|fontWeight|fontFamily|fontSizeFactor|fontSizeDelta|'
  r'fontWeightDelta)\s*:',
);
final RegExp _bannedWidget = RegExp(
  '\\b(${_bannedWidgets.join('|')})\\b\\s*[.(]',
);
final RegExp _ignoreComment = RegExp(r'//\s*alg-ignore:\s*(\S.*)?$');

void main(List<String> arguments) {
  final files = _dartFiles(arguments);

  if (files.isEmpty) {
    _fail('файлы не найдены (искали в ${_searchRoots.join(', ')})');
  }

  final issues = <String>[];

  for (final file in files) {
    final found = findUiKitIssues(file.readAsStringSync());

    for (final issue in found) {
      issues.add('${file.path}:${issue.line} — ${issue.message}');
    }
  }

  if (issues.isEmpty) {
    stdout.writeln(
      'Дизайн-кит: ${files.length} файлов проверено, '
      'хардкода цветов и шрифтов нет'
      '${banMaterialWidgets ? ', голого Material тоже' : ''}.',
    );

    return;
  }

  stderr.writeln('Дизайн-кит: правило нарушено — берите виджет и токены кита.');
  for (final issue in issues) {
    stderr.writeln('  • $issue');
  }
  stderr.writeln(
    '  Каталог виджетов: docs/design.md. '
    'Осознанное исключение помечается `// alg-ignore: причина`.',
  );
  exit(1);
}

/// Найденное нарушение: номер строки (с единицы) и объяснение.
typedef UiKitIssue = ({int line, String message});

/// Ищет в исходнике хардкод цвета, шрифта и — при [banMaterial] — голые
/// Material-компоненты. По умолчанию [banMaterial] = [banMaterialWidgets].
///
/// Комментарии и строковые литералы из поиска исключены: `'Color(0xFF…)'`
/// в тексте документации — не нарушение.
List<UiKitIssue> findUiKitIssues(
  String source, {
  bool banMaterial = banMaterialWidgets,
}) {
  final masked = _maskCommentsAndStrings(source);
  final lines = source.split('\n');
  final lineStarts = _lineStarts(source);

  final issues = <UiKitIssue>[];

  void report(int offset, String message) {
    final line = _lineOf(lineStarts, offset);

    if (_isSuppressed(lines, line)) return;

    issues.add((line: line, message: message));
  }

  for (final match in _colorConstructor.allMatches(masked)) {
    report(match.start, 'цвет задан напрямую — берите роль из `context.alg`');
  }

  for (final match in _materialPalette.allMatches(masked)) {
    report(
      match.start,
      'палитра Material — в ките свои цвета, см. `AlgColors`',
    );
  }

  // Конструктор стиля и переопределение стиля кита — один и тот же признак:
  // среди аргументов есть размер, начертание или семейство шрифта.
  void reportFontArguments(RegExp opener, String message) {
    for (final match in opener.allMatches(masked)) {
      if (_fontArguments.hasMatch(_argumentSpan(masked, match.end - 1))) {
        report(match.start, message);
      }
    }
  }

  reportFontArguments(
    _textStyleConstructor,
    'размер или начертание шрифта заданы вручную — '
    'берите стиль из `AlgTypography` (`copyWith` для цвета разрешён)',
  );
  reportFontArguments(
    _styleOverride,
    'шрифт переопределён в `copyWith`/`apply` — берите другой стиль '
    '`AlgTypography`; менять разрешено только цвет',
  );

  final bannedMatches = banMaterial
      ? _bannedWidget.allMatches(masked)
      : const <RegExpMatch>[];

  for (final match in bannedMatches) {
    report(
      match.start,
      'голый ${match.group(1)} — у кита есть свой виджет, '
      'см. docs/design.md',
    );
  }

  return issues..sort((first, second) => first.line.compareTo(second.line));
}

/// Заменяет содержимое комментариев и строк пробелами, сохраняя длину и
/// переводы строк: смещения совпадают с исходником.
String _maskCommentsAndStrings(String source) {
  final masked = List<String>.of(source.split(''));
  final length = source.length;

  var index = 0;

  while (index < length) {
    final rest = source.substring(index);

    if (rest.startsWith('//')) {
      index = _mask(masked, source, index, _lineEnd(source, index));
      continue;
    }

    if (rest.startsWith('/*')) {
      final end = source.indexOf('*/', index + 2);
      index = _mask(masked, source, index, end < 0 ? length : end + 2);
      continue;
    }

    final quote = _stringOpener(rest);

    if (quote != null) {
      index = _mask(masked, source, index, _stringEnd(source, index, quote));
      continue;
    }

    index++;
  }

  return masked.join();
}

/// Открывающая кавычка с учётом `r`-префикса и тройных кавычек.
String? _stringOpener(String rest) {
  final body = rest.startsWith('r') ? rest.substring(1) : rest;

  for (final quote in const <String>["'''", '"""', "'", '"']) {
    if (body.startsWith(quote)) return quote;
  }

  return null;
}

/// Конец строкового литерала: закрывающая кавычка того же вида либо конец файла.
int _stringEnd(String source, int start, String quote) {
  var index = source.indexOf(quote, start) + quote.length;

  while (index < source.length) {
    if (source[index] == r'\') {
      index += 2;
      continue;
    }

    if (source.startsWith(quote, index)) return index + quote.length;

    // Однострочный литерал не переживает перевод строки: незакрытая кавычка
    // не должна съесть остаток файла.
    if (quote.length == 1 && source[index] == '\n') return index;

    index++;
  }

  return source.length;
}

int _mask(List<String> masked, String source, int start, int end) {
  for (var index = start; index < end && index < source.length; index++) {
    if (source[index] != '\n') masked[index] = ' ';
  }

  return end;
}

int _lineEnd(String source, int from) {
  final end = source.indexOf('\n', from);

  return end < 0 ? source.length : end;
}

/// Текст аргументов конструктора от открывающей скобки до парной закрывающей.
String _argumentSpan(String source, int openParen) {
  var depth = 0;

  for (var index = openParen; index < source.length; index++) {
    final char = source[index];

    if (char == '(') depth++;
    if (char == ')') {
      depth--;
      if (depth == 0) return source.substring(openParen, index + 1);
    }
  }

  return source.substring(openParen);
}

/// Подавление действует на самой строке и в комментарии над ней. Комментарий
/// читается целиком, а не одной строкой: причина длиннее строки — обычное дело,
/// и перенос не должен молча отключать подавление.
bool _isSuppressed(List<String> lines, int line) {
  if (_hasIgnoreWithReason(lines, line)) return true;

  // Вверх по сплошному блоку комментариев над строкой.
  for (var candidate = line - 1; candidate >= 1; candidate--) {
    final text = lines[candidate - 1].trim();

    if (!text.startsWith('//')) return false;
    if (_hasIgnoreWithReason(lines, candidate)) return true;
  }

  return false;
}

/// `// alg-ignore:` с непустой причиной. Без причины подавление не работает:
/// молчаливое исключение ничем не лучше нарушения.
bool _hasIgnoreWithReason(List<String> lines, int line) {
  if (line < 1 || line > lines.length) return false;

  final match = _ignoreComment.firstMatch(lines[line - 1]);

  return match != null && (match.group(1) ?? '').trim().isNotEmpty;
}

List<int> _lineStarts(String source) {
  final starts = <int>[0];

  for (var index = 0; index < source.length; index++) {
    if (source[index] == '\n') starts.add(index + 1);
  }

  return starts;
}

int _lineOf(List<int> lineStarts, int offset) {
  var low = 0;
  var high = lineStarts.length - 1;

  while (low < high) {
    final middle = (low + high + 1) ~/ 2;

    if (lineStarts[middle] <= offset) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }

  return low + 1;
}

/// Файлы для проверки: переданные аргументами каталоги либо `lib` приложения
/// и `lib` модулей. Генерированное и сборочное — мимо.
List<File> _dartFiles(List<String> arguments) {
  final roots = arguments.isNotEmpty ? arguments : _searchRoots;
  final files = <File>[];

  for (final root in roots) {
    final directory = Directory(root);

    if (!directory.existsSync()) continue;

    for (final entity
        in directory.listSync(recursive: true).whereType<File>()) {
      if (_isChecked(entity.path)) files.add(entity);
    }
  }

  return files..sort((first, second) => first.path.compareTo(second.path));
}

bool _isChecked(String path) {
  if (!path.endsWith('.dart')) return false;
  if (path.contains('/build/') || path.contains('/.')) return false;
  if (path.endsWith('.g.dart') ||
      path.endsWith('.freezed.dart') ||
      path.endsWith('.gr.dart')) {
    return false;
  }
  if (path.contains('/localization/generated/')) return false;
  // Модули и пакеты проверяются только внутри lib/: тесты вольны собирать
  // что угодно, там правило кита не действует.
  if ((path.startsWith('modules/') || path.startsWith('packages/')) &&
      !path.contains('/lib/')) {
    return false;
  }

  return _excludedPaths.every((excluded) => !path.contains(excluded));
}

Never _fail(String reason) {
  stderr.writeln('Дизайн-кит: $reason.');
  exit(1);
}
