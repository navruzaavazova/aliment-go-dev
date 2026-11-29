part of 'case_hub_bloc.dart';

sealed class CaseHubEvent extends BaseEvent {
  const CaseHubEvent();
}

/// Загрузка дела. Оба вида — одной очередью: тихий перезапрос сбрасывает
/// запомненное в use case, и посреди «Повторить» это уронило бы запрос.
sealed class CaseHubLoadEvent extends CaseHubEvent {
  const CaseHubLoadEvent();
}

/// Загрузить: экран открыт или «Повторить».
final class CaseHubRequested extends CaseHubLoadEvent {
  const CaseHubRequested();
}

/// Вернулись на S3 — тихо перечитать.
final class CaseHubRefreshed extends CaseHubLoadEvent {
  const CaseHubRefreshed();
}

/// Заголовок «Факты дела» — свернуть или раскрыть все факты (AG-0051).
final class CaseHubFactsToggled extends CaseHubEvent {
  const CaseHubFactsToggled();
}

/// Раскрыть или свернуть секцию фактов.
final class CaseHubFactToggled extends CaseHubEvent {
  const CaseHubFactToggled(this.kind);

  final FactSectionKind kind;

  @override
  List<Object?> get props => [kind];
}

/// «Заполнить» у пустой секции.
final class CaseHubFillTapped extends CaseHubEvent {
  const CaseHubFillTapped();
}

/// «Открыть план» и «Все документы».
final class CaseHubPlanTapped extends CaseHubEvent {
  const CaseHubPlanTapped();
}

/// Кнопка нижней панели и действие плашки «план устарел».
final class CaseHubMainActionTapped extends CaseHubEvent {
  const CaseHubMainActionTapped();
}

final class CaseHubBackTapped extends CaseHubEvent {
  const CaseHubBackTapped();
}

/// «К списку дел» на «Дело не найдено».
final class CaseHubToCasesTapped extends CaseHubEvent {
  const CaseHubToCasesTapped();
}

/// `more_horiz` в шапке — шит «Действия с делом» (AG-0031).
final class CaseHubActionsTapped extends CaseHubEvent {
  const CaseHubActionsTapped();
}

final class CaseHubActionChosen extends CaseHubEvent {
  const CaseHubActionChosen(this.action);

  final CaseAction action;

  @override
  List<Object?> get props => [action];
}

/// «Удалить» в диалоге — удаление в очередь, назад на S2: тост «Отменить»
/// показывает S2 (SPEC §3).
final class CaseHubDeleteConfirmed extends CaseHubEvent {
  const CaseHubDeleteConfirmed();
}

/// «Завершить» в диалоге — и «Повторить».
final class CaseHubArchiveConfirmed extends CaseHubEvent {
  const CaseHubArchiveConfirmed();
}

/// «Вернуть в работу» — без диалога (SPEC §4); и «Повторить».
final class CaseHubRestoreTapped extends CaseHubEvent {
  const CaseHubRestoreTapped();
}

/// «Мои подачи» у завершённого дела.
final class CaseHubSubmissionsTapped extends CaseHubEvent {
  const CaseHubSubmissionsTapped();
}

/// «Вся история» — S10 (AG-0033).
final class CaseHubHistoryTapped extends CaseHubEvent {
  const CaseHubHistoryTapped();
}
