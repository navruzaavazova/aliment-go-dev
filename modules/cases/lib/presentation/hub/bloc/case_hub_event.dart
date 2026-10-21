part of 'case_hub_bloc.dart';

sealed class CaseHubEvent extends BaseEvent {
  const CaseHubEvent();
}

/// Загрузить: экран открыт или «Повторить».
final class CaseHubRequested extends CaseHubEvent {
  const CaseHubRequested();
}

/// Вернулись на S3 — тихо перечитать.
final class CaseHubRefreshed extends CaseHubEvent {
  const CaseHubRefreshed();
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
