import 'dart:io';

/// Корень сабмодуля спеки `spec/` относительно модуля: `flutter test`
/// запускается из папки модуля. Банк вопросов лежит в спеке (D95,
/// `spec/docs/backend/spec-repo.md`).
const String _specRoot = '../../spec';

/// Файл спеки по пути внутри неё — `question_bank/v5.json`. Сабмодуль
/// не инициализирован (каталога нет или он пуст) — тест падает с подсказкой,
/// а не пропускается: молчаливый пропуск дал бы ложный зелёный (D95).
File specFile(String path) {
  final dir = Directory(_specRoot);
  if (!dir.existsSync() || dir.listSync().isEmpty) {
    throw StateError(
      'сабмодуль `spec/` не инициализирован: `git submodule update --init`',
    );
  }

  return File('$_specRoot/$path');
}
