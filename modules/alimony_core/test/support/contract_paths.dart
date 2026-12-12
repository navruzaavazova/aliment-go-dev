import 'dart:convert';
import 'dart:io';

/// Корень сабмодуля спеки `spec/` относительно пакета: `dart test`
/// запускается из `modules/alimony_core`. Договор лежит в спеке (D95,
/// `spec/docs/backend/spec-repo.md`).
const String _specRoot = '../../spec';

/// Корень спеки. Сабмодуль не инициализирован (каталога нет или он пуст) —
/// тест падает с подсказкой, а не пропускается: молчаливый пропуск дал бы
/// ложный зелёный (D95).
String get specRoot {
  final dir = Directory(_specRoot);
  if (!dir.existsSync() || dir.listSync().isEmpty) {
    throw StateError(
      'сабмодуль `spec/` не инициализирован: `git submodule update --init`',
    );
  }

  return _specRoot;
}

/// Каталог `contract/` в спеке.
String get contractRoot => '$specRoot/contract';

/// Разобранный JSON-файл из `contract/` по пути внутри него.
Object? readContractJson(String path) =>
    readJsonFile(File('$contractRoot/$path'));

/// Разобранный JSON-файл.
Object? readJsonFile(File file) => jsonDecode(file.readAsStringSync());

/// JSON-файлы каталога внутри `contract/`, по имени.
List<File> contractJsonFiles(String dir) =>
    Directory('$contractRoot/$dir')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
