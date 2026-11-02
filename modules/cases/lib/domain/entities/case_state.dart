import 'package:case_data/case_data.dart';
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
  const CaseState.localDraft({
    required bool finished,
    required IntakeProgress step,
  }) : kind = CaseStateKind.draft,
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

  /// Шаг анкеты и всего шагов ветки у [DraftVariant.step].
  final IntakeProgress? draftStep;

  final List<CaseCounter> counters;

  /// Как подписать выход — одно правило для карточки и «Сейчас»:
  /// истёк срок жалобы → отписка (справка, уведомление) → отказ или
  /// определение с идущим сроком → без срока (отказ по 157 УК). Не выход —
  /// `null`.
  AppealVariant? get appealVariant => switch ((appealDeadline, appealExit)) {
    (null, _) || (_, null) => null,
    (AppealDeadline.expired, _) => AppealVariant.expired,
    (_, AppealExit.formalReply) => AppealVariant.formalReply,
    (AppealDeadline.running, AppealExit.ruling) => AppealVariant.ruling,
    (AppealDeadline.running, AppealExit.refusal) => AppealVariant.refusal,
    (AppealDeadline.none, _) => AppealVariant.noDeadline,
  };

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

/// Подпись и текст «Сейчас» выхода (Д-96, Д-97) — [CaseState.appealVariant].
enum AppealVariant {
  /// Отказ, срок жалобы идёт — «жалобу до D».
  refusal,

  /// Определение, срок идёт — «жалобу в суд до D».
  ruling,

  /// Отписка, справка, уведомление — «жалоба добавлена в план» или
  /// «можно обжаловать».
  formalReply,

  /// Отказ без срока (157 УК) — «жалоба без срока».
  noDeadline,

  /// Срок жалобы истёк — «срок жалобы истёк D».
  expired,
}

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
