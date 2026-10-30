import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Уточнение раскрытого хода S10, готовое к показу: текст вопроса из банка
/// и ответ (SPEC AG-0033 §2). Подписи «Не знаю» и прочие — в словаре:
/// здесь только что показать.
class ClarificationLine extends Equatable {
  const ClarificationLine({required this.question, required this.answer});

  final String question;
  final ClarificationAnswer answer;

  @override
  List<Object?> get props => [question, answer];
}

/// Ответ уточнения.
sealed class ClarificationAnswer extends Equatable {
  const ClarificationAnswer();

  @override
  List<Object?> get props => [];
}

/// Подписи вариантов банка или ответ как есть (`text`, `region`).
final class ClarificationLabels extends ClarificationAnswer {
  const ClarificationLabels(this.labels);

  final List<String> labels;

  @override
  List<Object?> get props => [labels];
}

/// «Да» с периодом годами (D66): [label] — подпись варианта.
final class ClarificationFollowUp extends ClarificationAnswer {
  const ClarificationFollowUp({required this.label, this.period});

  final String label;
  final YearPeriod? period;

  @override
  List<Object?> get props => [label, period];
}

/// «Не знаю» — стало допущением плана.
final class ClarificationUnknown extends ClarificationAnswer {
  const ClarificationUnknown();
}

/// Ответ `fields` (работодатель): значение с ПДн сервер не отдаёт (D66).
final class ClarificationWithheld extends ClarificationAnswer {
  const ClarificationWithheld();
}

/// Форма, которой клиент не знает (число, дата, период).
final class ClarificationUnavailable extends ClarificationAnswer {
  const ClarificationUnavailable();
}
