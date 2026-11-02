import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_step.dart';

/// Шаги анкеты по статусу производства (AG-0034, D73).
///
/// - «Возбуждено», статус не выбран или `unknown` — все семь шагов:
///   статус, стороны, дети, ИД, S4.4, S4.6, подачи.
/// - «Не возбуждено» и «Окончено» — пять: статус, стороны, дети, ИД, S4.4;
///   дальше — ситуация. О должнике и подачах в этих ветках не спрашиваем.
///
/// Номер, прогресс и соседи шага, которого в маршруте нет (черновик стоял
/// на S4.6, а статус сменили), считаются как за последним шагом: номер —
/// [count], следующего нет, предыдущий — последний шаг маршрута.
final class IntakeRoute extends Equatable {
  const IntakeRoute._(this.steps);

  factory IntakeRoute.of(EnforcementStatus? status) => switch (status) {
    EnforcementStatus.notOpened || EnforcementStatus.closed => short,
    EnforcementStatus.active || EnforcementStatus.unknown || null => full,
  };

  /// «Возбуждено» — анкета целиком.
  static const IntakeRoute full = IntakeRoute._(IntakeStep.values);

  /// «Не возбуждено» и «Окончено» — без S4.6 и подач.
  static const IntakeRoute short = IntakeRoute._(<IntakeStep>[
    IntakeStep.status,
    IntakeStep.parties,
    IntakeStep.children,
    IntakeStep.writ,
    IntakeStep.enforcement,
  ]);

  /// Шаги в порядке прохождения.
  final List<IntakeStep> steps;

  /// Всего шагов — «шаг N из M».
  int get count => steps.length;

  /// Последний шаг — после него ситуация (S5).
  IntakeStep get last => steps.last;

  bool contains(IntakeStep step) => steps.contains(step);

  /// Номер шага 1…[count] для «Анкета · шаг N из M».
  int number(IntakeStep step) {
    final index = steps.indexOf(step);

    return index < 0 ? count : index + 1;
  }

  /// Прогресс в шапке — доля пройденных шагов: 1/M … M/M.
  double progress(IntakeStep step) => number(step) / count;

  /// Следующий шаг или `null` на последнем — дальше ситуация (S5).
  IntakeStep? next(IntakeStep step) {
    final index = steps.indexOf(step);

    return index < 0 || index == steps.length - 1 ? null : steps[index + 1];
  }

  /// Предыдущий шаг или `null` на первом — «назад» выходит из анкеты.
  IntakeStep? previous(IntakeStep step) {
    final index = steps.indexOf(step);
    if (index < 0) return last;

    return index == 0 ? null : steps[index - 1];
  }

  /// Анкета пройдена — пройдены все шаги маршрута.
  bool isFinished(Set<IntakeStep> completedSteps) =>
      completedSteps.containsAll(steps);

  @override
  List<Object?> get props => [steps];
}
