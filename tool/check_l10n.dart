import 'dart:io';

/// Проверка свежести локализации: сгенерированный Dart совпадает с ARB.
/// Часть `melos run analyze`.
///
/// Генерация лежит в git (D34), поэтому правка ARB без `melos run l10n` даёт
/// рассинхрон, который компилятор не заметит: новый ключ просто не появится,
/// а поправленный текст останется старым. Сверка ru/uz, как в olamiz, при одном
/// словаре бессмысленна.
///
/// Как работает: для каждого пакета с `l10n.yaml` в [_searchRoots] копирует
/// `output-dir` во временную папку, генерирует на место и сравнивает побайтно.
/// Исходная генерация возвращается в `finally` — рабочее дерево не меняется.
/// Генерировать сразу во временную папку нельзя: при наличии `l10n.yaml`
/// `gen-l10n` игнорирует флаги командной строки, в том числе `--output-dir`.
///
/// Запуск: `fvm dart tool/check_l10n.dart`.
const List<String> _searchRoots = <String>['packages', 'modules'];

const List<String> _genL10nArgs = <String>['flutter', 'gen-l10n'];

final RegExp _outputDirPattern = RegExp(
  r'^output-dir:\s*(\S+)\s*$',
  multiLine: true,
);

void main() {
  final configs = _l10nConfigs();

  if (configs.isEmpty) {
    _fail('l10n.yaml не найден (искали в ${_searchRoots.join(', ')})');
  }

  var hasIssues = false;

  for (final config in configs) {
    // Именно так, а не `hasIssues || _check(...)`: проверить надо все пакеты,
    // а не остановиться на первом сломанном.
    hasIssues = _check(config) || hasIssues;
  }

  if (hasIssues) {
    stderr.writeln('Сгенерируйте локализацию: fvm dart run melos run l10n');
    exit(1);
  }

  stdout.writeln('l10n: генерация совпадает с ARB (${configs.length} пак.)');
}

/// Все `l10n.yaml` в пакетах, кроме артефактов сборки и служебных папок.
List<File> _l10nConfigs() {
  final found = <File>[];

  for (final root in _searchRoots) {
    final directory = Directory(root);

    if (!directory.existsSync()) {
      continue;
    }

    for (final entity
        in directory.listSync(recursive: true).whereType<File>()) {
      if (entity.uri.pathSegments.last == 'l10n.yaml' &&
          !entity.path.contains('/.') &&
          !entity.path.contains('/build/')) {
        found.add(entity);
      }
    }
  }

  return found..sort((a, b) => a.path.compareTo(b.path));
}

/// Сверяет генерацию одного пакета. `true` — нашлись расхождения.
bool _check(File config) {
  final packageDir = config.parent;
  final match = _outputDirPattern.firstMatch(config.readAsStringSync());
  final outputPath = match?.group(1);

  if (outputPath == null) {
    stderr.writeln('${config.path}: нет output-dir');

    return true;
  }

  final output = Directory('${packageDir.path}/$outputPath');
  final backup = Directory.systemTemp.createTempSync('check_l10n_');

  try {
    _copy(output, backup);

    final result = Process.runSync(
      'fvm',
      _genL10nArgs,
      workingDirectory: packageDir.path,
    );

    if (result.exitCode != 0) {
      stderr
        ..writeln('${packageDir.path}: gen-l10n упал')
        ..writeln(result.stderr)
        ..writeln(result.stdout);

      return true;
    }

    final issues = _diff(committed: backup, generated: output);

    for (final issue in issues) {
      stderr.writeln('${output.path}: $issue');
    }

    return issues.isNotEmpty;
  } finally {
    // Возвращаем закоммиченное состояние как было — даже если генерация упала.
    if (output.existsSync()) {
      output.deleteSync(recursive: true);
    }
    _copy(backup, output);
    backup.deleteSync(recursive: true);
  }
}

/// Расхождения закоммиченной и свежей генерации: лишние, отсутствующие,
/// отличающиеся файлы.
List<String> _diff({
  required Directory committed,
  required Directory generated,
}) {
  final before = _files(committed);
  final after = _files(generated);
  final issues = <String>[];

  for (final name in after.keys) {
    final old = before[name];

    if (old == null) {
      issues.add('$name не сгенерирован');
    } else if (!_sameBytes(old, after[name])) {
      issues.add('$name устарел');
    }
  }

  for (final name in before.keys) {
    if (!after.containsKey(name)) {
      issues.add('$name лишний: словаря для него больше нет');
    }
  }

  return issues;
}

/// Файлы папки: относительный путь → файл.
Map<String, File> _files(Directory directory) {
  if (!directory.existsSync()) {
    return <String, File>{};
  }

  final prefix = directory.path.length + 1;

  return <String, File>{
    for (final file in directory.listSync(recursive: true).whereType<File>())
      file.path.substring(prefix): file,
  };
}

bool _sameBytes(File a, File? b) {
  if (b == null) {
    return false;
  }

  final left = a.readAsBytesSync();
  final right = b.readAsBytesSync();

  if (left.length != right.length) {
    return false;
  }

  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) {
      return false;
    }
  }

  return true;
}

void _copy(Directory from, Directory to) {
  if (!from.existsSync()) {
    return;
  }

  to.createSync(recursive: true);

  for (final entity in from.listSync(recursive: true)) {
    final target = '${to.path}${entity.path.substring(from.path.length)}';

    if (entity is Directory) {
      Directory(target).createSync(recursive: true);
    } else if (entity is File) {
      File(target).parent.createSync(recursive: true);
      entity.copySync(target);
    }
  }
}

Never _fail(String message) {
  stderr.writeln('check_l10n: $message');
  exit(1);
}
