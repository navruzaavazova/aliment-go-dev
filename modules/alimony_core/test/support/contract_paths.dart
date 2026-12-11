import 'dart:convert';
import 'dart:io';

/// Каталог `contract/` относительно пакета: `dart test` запускается
/// из `modules/alimony_core`. Контракт переедет в репозиторий спеки
/// (`docs/backend/spec-repo.md`, Q96) — поменяется только эта строка.
const String contractRoot = '../../contract';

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
