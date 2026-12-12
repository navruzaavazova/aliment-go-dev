import 'dart:convert';
import 'dart:io';

import 'package:json_schema/json_schema.dart';
import 'package:yaml/yaml.dart';

/// Корень репозитория приложения: `dart test` запускается
/// из `tool/contract_test`.
final Directory repoRoot = Directory(
  Directory.current.uri.resolve('../..').toFilePath(),
).absolute;

/// Корень сабмодуля спеки `spec/`: договор лежит в спеке (D95,
/// `spec/docs/backend/spec-repo.md`). Сабмодуль не инициализирован (каталога
/// нет или он пуст) — тест падает с подсказкой, а не пропускается: молчаливый
/// пропуск дал бы ложный зелёный.
final Directory specRoot = _specRoot();

/// Каталог `contract/` в спеке.
final Directory contractDir = Directory('${specRoot.path}/contract');

/// HTTP API в спеке — ссылается на `contract/` через `$ref`.
final File openapiFile = File('${specRoot.path}/docs/api/openapi.yaml');

Directory _specRoot() {
  final dir = Directory('${repoRoot.path}spec');
  if (!dir.existsSync() || dir.listSync().isEmpty) {
    throw StateError(
      'сабмодуль `spec/` не инициализирован: `git submodule update --init`',
    );
  }

  return dir;
}

/// Файлы `contract/` с заданным окончанием, рекурсивно, по пути.
List<File> contractFiles(String suffix) =>
    contractDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith(suffix))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

/// Документ JSON или YAML как обычные `Map` / `List` Dart. YAML читается
/// по 1.2: `yes`, `no` и даты без кавычек остаются строками.
Object? readDocument(File file) {
  final text = file.readAsStringSync();

  return file.path.endsWith('.json')
      ? jsonDecode(text)
      : _plain(loadYaml(text));
}

/// Путь файла относительно корня спеки — для сообщений: `contract/…`,
/// `docs/api/openapi.yaml`.
String relative(File file) => file.absolute.path
    .substring(specRoot.path.length)
    .replaceFirst(RegExp('^/'), '');

/// Схема из файла: черновик 2020-12 задан явно, `$ref` на соседние файлы
/// читаются с диска относительно файла схемы.
JsonSchema schemaOf(File file) => JsonSchema.create(
  readDocument(file)!,
  schemaVersion: SchemaVersion.draft2020_12,
  fetchedFromUri: file.absolute.uri,
  refProvider: RefProvider.sync(_provide),
);

Map<String, dynamic>? _provide(String ref) {
  final uri = Uri.parse(ref).removeFragment();
  if (uri.scheme != 'file') return null;
  final file = File.fromUri(uri);
  if (!file.existsSync()) return null;

  return readDocument(file)! as Map<String, dynamic>;
}

Object? _plain(Object? node) => switch (node) {
  final YamlMap map => <String, dynamic>{
    for (final entry in map.entries) entry.key as String: _plain(entry.value),
  },
  final YamlList list => [for (final item in list) _plain(item)],
  _ => node,
};
