import 'dart:io';

import 'package:test/test.dart';

import 'support/contract_files.dart';

/// Каждая ссылка в `docs/api/openapi.yaml` и `contract/` ведёт в существующий
/// файл и узел: свой резолвер, от валидатора не зависит. `contract/` ссылается
/// только внутрь себя — договор не зависит от HTTP API (D88).
void main() {
  final contractJson = contractFiles('.json');
  final documents = [openapiFile, ...contractJson];

  for (final file in documents) {
    final refs = _refs(readDocument(file)).toList();

    test('${relative(file)} — все \$ref разрешаются (${refs.length})', () {
      final broken = [
        for (final ref in refs)
          if (!_resolves(file, ref)) ref,
      ];

      expect(broken, isEmpty);
    });
  }

  for (final file in contractJson) {
    test('${relative(file)} — ссылки только внутрь contract/', () {
      final outside = [
        for (final ref in _refs(readDocument(file)))
          if (!_target(file, ref).file.path.startsWith('${contractDir.path}/'))
            ref,
      ];

      expect(outside, isEmpty);
    });
  }
}

/// Значения `$ref` и `discriminator.mapping` документа.
Iterable<String> _refs(Object? node) sync* {
  if (node is Map) {
    for (final MapEntry(:key, :value) in node.entries) {
      if (key == r'$ref' && value is String) {
        yield value;
      } else if (key == 'mapping' && value is Map) {
        yield* value.values.whereType<String>();
      } else {
        yield* _refs(value);
      }
    }
  } else if (node is List) {
    for (final item in node) {
      yield* _refs(item);
    }
  }
}

({File file, String pointer}) _target(File from, String ref) {
  final hash = ref.indexOf('#');
  final path = hash < 0 ? ref : ref.substring(0, hash);
  final pointer = hash < 0 ? '' : ref.substring(hash + 1);
  final file = path.isEmpty
      ? from.absolute
      : File.fromUri(from.absolute.uri.resolve(path));

  return (file: file, pointer: pointer);
}

bool _resolves(File from, String ref) {
  final target = _target(from, ref);
  if (!target.file.existsSync()) return false;

  Object? node = readDocument(target.file);
  for (final segment in target.pointer.split('/').skip(1)) {
    final key = Uri.decodeComponent(segment)
        .replaceAll('~1', '/')
        .replaceAll('~0', '~');
    if (node is Map && node.containsKey(key)) {
      node = node[key];
    } else if (node is List) {
      final index = int.tryParse(key);
      if (index == null || index >= node.length) return false;
      node = node[index];
    } else {
      return false;
    }
  }

  return true;
}
