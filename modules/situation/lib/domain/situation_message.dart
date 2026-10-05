import 'package:situation/domain/entities/situation_hint.dart';

/// `message` хода с S5 (D49): текст поля без пробелов по краям и, если
/// отмечены чипсы, их формулировки нумерованным списком после пустой строки —
/// в порядке чипсов на экране, а не в порядке нажатий.
///
/// ```
/// Пристав за год ничего не сделал…
///
/// 1. Пристав бездействует
/// 2. Скрывает доход
/// ```
String composeSituationMessage(String text, Set<SituationHint> hints) {
  final body = text.trim();
  final selected = SituationHint.values.where(hints.contains).toList();

  if (selected.isEmpty) return body;

  final lines = <String>[
    for (final (index, hint) in selected.indexed)
      '${index + 1}. ${hint.phrase}',
  ];

  return '$body\n\n${lines.join('\n')}';
}

/// Начало строки «Это не так» на S8 (D58). Как формулировки чипсов
/// [SituationHint.phrase] (D49), это данные хода для модели, а не текст
/// экрана: в ARB его нет, `message` от локали не зависит. Формулировка —
/// ⏳ Q45.
const String assumptionCorrectionPrefix = 'Неверно: ';

/// Текст поля S5 после «Это не так» у допущения [assumption] (D58):
/// пустая строка и «Неверно: {допущение}» в конце, курсор встанет за ней.
///
/// Такая строка в тексте уже есть (вернулись «назад» и снова нажали) —
/// текст не меняется. Строка сравнивается целиком, без пробелов по краям:
/// «Неверно: X» внутри «Неверно: X и Y» — не дубль.
String appendAssumptionCorrection(String text, String assumption) {
  final disputed = assumption.trim();
  if (disputed.isEmpty) return text;

  final line = '$assumptionCorrectionPrefix$disputed';
  if (text.split('\n').any((existing) => existing.trim() == line)) return text;

  final body = text.trimRight();

  return body.isEmpty ? line : '$body\n\n$line';
}
