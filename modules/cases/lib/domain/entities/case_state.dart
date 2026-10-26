import 'package:equatable/equatable.dart';

/// Состояние дела для карточки, «Сейчас» и порядка S2: главное [kind]
/// и до двух [counters] по приоритету. Подписи собирает представление.
class CaseState extends Equatable {
  const CaseState({
    this.kind,
    this.appealExit,
    this.appealDeadline,
    this.draftVariant,
    this.draftStep,
    this.counters = const <CaseCounter>[],
  });

  /// Анкета на устройстве, по которой дела нет.
  const CaseState.localDraft({required bool finished, required int step})
    : kind = CaseStateKind.draft,
      appealExit = null,
      appealDeadline = null,
      draftVariant = finished ? DraftVariant.noPlan : DraftVariant.step,
      draftStep = step,
      counters = const <CaseCounter>[];

  /// `null` — сказать нечего: без пилюли (по SPEC §1 так не бывает).
  final CaseStateKind? kind;

  /// У [CaseStateKind.appeal].
  final AppealExit? appealExit;
  final AppealDeadline? appealDeadline;

  /// У [CaseStateKind.draft].
  final DraftVariant? draftVariant;

  /// Шаг 1–6 у [DraftVariant.step].
  final int? draftStep;

  final List<CaseCounter> counters;

  @override
  List<Object?> get props => [
    kind,
    appealExit,
    appealDeadline,
    draftVariant,
    draftStep,
    counters,
  ];
}

/// Главное состояние карточки дела (AG-0030 SPEC §1, D69).
///
/// Объявлены по приоритету: индекс — уровень, меньше — срочнее. Порядок
/// ждёт клиента (⏳ Q60, К-3): поменяется — меняется объявление, сортировка
/// и «Сейчас» следуют за ним.
enum CaseStateKind {
  /// 1 — срок ответа по подаче вышел.
  overdue,

  /// 2 — пришёл ответ-выход, жалоба не подана.
  appeal,

  /// 3 — последний ход закончился `stop`.
  stop,

  /// 4 — документам плана не хватает данных.
  needsFields,

  /// 5 — готовые документы не поданы.
  ready,

  /// 6 — план устарел.
  planStale,

  /// Идёт ход модели (Д-93): между 6 и 7, в «Сейчас» не попадает.
  analyzing,

  /// 7 — ждём ответа по подачам.
  awaitingReply,

  /// 8 — анкета не закончена, плана нет.
  draft;

  /// Уровни 1–6 — «Сейчас» и «Ещё N дел».
  bool get needsAction => index <= planStale.index;

  /// Уровни 1–3 — стекло, `borderError` и иконка в «Сейчас».
  bool get isUrgent => index <= stop.index;
}

/// Что пришло в ответ у [CaseStateKind.appeal] — пилюля карточки.
/// Справка и уведомление — как отписка (Д-96 б); незнакомое — отказ (D69).
enum AppealExit { refusal, ruling, formalReply }

/// Срок жалобы у [CaseStateKind.appeal].
enum AppealDeadline {
  /// Идёт: последний день — сегодня или позже.
  running,

  /// Срока нет: отписка, справка, уведомление, отказ по 157 УК.
  none,

  /// Истёк (Д-97).
  expired,
}

/// Чем подписан черновик (SPEC §1 #8, Д-98, Д-102).
enum DraftVariant {
  /// Анкета на этом устройстве не закончена — «анкета N из 6».
  step,

  /// Анкеты на этом устройстве нет — «анкета на другом устройстве».
  elsewhere,

  /// Анкета закончена, плана нет (⏳ Д-102).
  noPlan,
}

/// Вторичное состояние того же дела — пилюля-счётчик (SPEC §2, Д-95).
enum CaseCounterKind { appeals, missingData, ready, planStale, awaitingReply }

class CaseCounter extends Equatable {
  const CaseCounter(this.kind, [this.count = 0]);

  final CaseCounterKind kind;

  /// У [CaseCounterKind.planStale] числа нет — `0`.
  final int count;

  @override
  List<Object?> get props => [kind, count];
}
