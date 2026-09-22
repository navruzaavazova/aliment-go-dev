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
