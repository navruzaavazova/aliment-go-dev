part of 'intake_flow_bloc.dart';

enum IntakeFlowStatus {
  /// Черновик читается, шага ещё нет — фон темы.
  opening,

  /// Анкета открыта на [IntakeFlowState.step].
  opened,

  /// Дело удалено с другого устройства — анкета закрывается.
  caseGone,
}

/// Откуда пришёл шаг — куда уезжает тело (SPEC §3, AG-0016).
enum IntakeStepDirection {
  /// Вход в анкету: шаг встаёт сразу, без анимации.
  none,

  /// «Дальше»: новое тело приходит справа, старое уходит влево.
  forward,

  /// «Назад»: зеркально.
  backward,
}

/// Что делает липкая кнопка оболочки. Подпись — ARB, выбирает её вид:
/// в блоке строк нет.
enum IntakeAction {
  /// «Дальше» — шаг статуса, S4.1–S4.4 и S4.6.
  next,

  /// «Ничего не подавали — к ситуации» — S4.5 без подач.
  toSituationEmpty,

  /// «К описанию ситуации» — S4.5 с подачами и S4.4 последним шагом
  /// ветки «не возбуждено» или «окончено» (D73).
  toSituation;

  /// Кнопка шага, пока тело не сообщило своё.
  static IntakeAction of(IntakeStep step, IntakeRoute route) => switch (step) {
    IntakeStep.submissions => IntakeAction.toSituationEmpty,
    _ when step == route.last => IntakeAction.toSituation,
    _ => IntakeAction.next,
  };
}

/// Состояние анкеты: какой шаг открыт, откуда он пришёл, по какому
/// маршруту идёт анкета и что с кнопкой.
///
/// Маршрут — по статусу производства последнего сохранённого черновика
/// (D73): он меняется, когда сохранён шаг статуса.
///
/// Шапку, прогресс и кнопку рисует оболочка по этому состоянию; тело шага —
/// экран шага со своим блоком.
class IntakeFlowState extends Equatable {
  const IntakeFlowState({
    this.status = IntakeFlowStatus.opening,
    this.step = IntakeStep.status,
    this.enforcementStatus,
    this.direction = IntakeStepDirection.none,
    this.chrome = const IntakeStepChrome(),
    this.visit = 0,
  });

  final IntakeFlowStatus status;
  final IntakeStep step;

  /// Статус производства черновика — от него маршрут и заголовок S4.4.
  final EnforcementStatus? enforcementStatus;

  final IntakeStepDirection direction;
  final IntakeStepChrome chrome;

  /// Номер захода на шаг — растёт с каждой сменой шага. Тело шага
  /// в оболочке отличается по нему, а не по [step]: при быстрых «Назад»
  /// и «Дальше» тело того же шага может ещё уезжать, пока приходит новое.
  final int visit;

  IntakeRoute get route => IntakeRoute.of(enforcementStatus);

  /// Другой шаг: кнопка — по умолчанию нового шага, пока его тело
  /// не сообщит своё. [enforcementStatus] — статус сохранённого черновика.
  IntakeFlowState moveTo(
    IntakeStep next,
    IntakeStepDirection direction, {
    required EnforcementStatus? enforcementStatus,
  }) => IntakeFlowState(
    status: status,
    step: next,
    enforcementStatus: enforcementStatus,
    direction: direction,
    chrome: IntakeStepChrome.of(next, IntakeRoute.of(enforcementStatus)),
    visit: visit + 1,
  );

  IntakeFlowState copyWith({
    IntakeFlowStatus? status,
    IntakeStepChrome? chrome,
  }) => IntakeFlowState(
    status: status ?? this.status,
    step: step,
    enforcementStatus: enforcementStatus,
    direction: direction,
    chrome: chrome ?? this.chrome,
    visit: visit,
  );

  @override
  List<Object?> get props => <Object?>[
    status,
    step,
    enforcementStatus,
    direction,
    chrome,
    visit,
  ];
}

/// Липкая кнопка оболочки — её состояние сообщает тело шага: сохранение
/// в полёте и что кнопка делает.
class IntakeStepChrome extends Equatable {
  const IntakeStepChrome({
    this.isSaving = false,
    this.action = IntakeAction.next,
  });

  /// Кнопка шага, пока тело не сообщило своё.
  IntakeStepChrome.of(IntakeStep step, IntakeRoute route)
    : this(action: IntakeAction.of(step, route));

  /// Черновик пишется: кнопка крутится и не нажимается, «назад» ждёт.
  final bool isSaving;

  final IntakeAction action;

  @override
  List<Object?> get props => <Object?>[isSaving, action];
}
