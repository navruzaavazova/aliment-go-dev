part of 'plan_bloc.dart';

sealed class PlanEvent extends BaseEvent {
  const PlanEvent();
}

/// Загрузить итог хода: экран открыт или «Повторить» на ошибке.
final class PlanRequested extends PlanEvent {
  const PlanRequested();
}

/// С S9 вернулись с изменениями (D61): перечитать ход и дело без скелета.
/// Не вышло — остаётся показанный план, без тоста.
final class PlanRefreshRequested extends PlanEvent {
  const PlanRefreshRequested();
}

/// «Пришёл ответ» у шага-ветки (D73).
final class PlanReplyArrivedTapped extends PlanEvent {
  const PlanReplyArrivedTapped(this.target);

  final PlanReplyTarget target;

  @override
  List<Object?> get props => [target];
}

/// «Изменить статус на «Не возбуждено»» у шага (`switch_status`, D84).
final class PlanStatusSwitchTapped extends PlanEvent {
  const PlanStatusSwitchTapped(this.status);

  final EnforcementStatus status;

  @override
  List<Object?> get props => [status];
}

/// Строка «Мои подачи» под шагами (AG-0023, D73).
final class PlanSubmissionsTapped extends PlanEvent {
  const PlanSubmissionsTapped();
}

/// «Назад» в шапке, системная «назад», «Вернуться к делу» на ошибке.
final class PlanBackTapped extends PlanEvent {
  const PlanBackTapped();
}

/// S8 в архиве: «Открыть» в баннере и «К текущему плану» (D72).
final class PlanToCurrentTapped extends PlanEvent {
  const PlanToCurrentTapped();
}

/// Тап по строке документа — S9.
final class PlanDocumentTapped extends PlanEvent {
  const PlanDocumentTapped(this.templateId);

  final String templateId;
}

/// «Ситуация изменилась» в липкой панели S8 и S8-wait — S5 с прошлым
/// текстом (D58).
final class PlanSituationChangedTapped extends PlanEvent {
  const PlanSituationChangedTapped();
}

/// «Это не так» у допущения — S5 со строкой «Неверно: {допущение}»
/// (D58, D72).
final class PlanAssumptionWrongTapped extends PlanEvent {
  const PlanAssumptionWrongTapped(this.assumption);

  final String assumption;
}

/// «Изменить ответ» на S8-stop — S5 дела (D72: без прошлого текста).
final class PlanEditAnswerTapped extends PlanEvent {
  const PlanEditAnswerTapped();
}

/// «Как найти юриста» на S8-stop (⏳ Q40).
final class PlanFindLawyerTapped extends PlanEvent {
  const PlanFindLawyerTapped();
}

/// «Скачать все»: полный комплект — сразу скачивание, есть «НУЖНЫ ДАННЫЕ» —
/// sheet «Готово N из M» (D56). Во время скачивания игнорируется.
final class PlanDownloadAllTapped extends PlanEvent {
  const PlanDownloadAllTapped({required this.archiveName});

  /// `Документы по алиментам {дата}.zip` — из словаря, у блока его нет.
  final String archiveName;
}

/// Запуск скачивания: «Скачать все» с полным комплектом, «Скачать готовые»
/// в sheet, «Повторить» в тосте, иконка `download` в строке. Одно
/// скачивание за раз — повторные нажатия отбрасываются (`droppable`).
final class PlanDownloadRequested extends PlanEvent {
  const PlanDownloadRequested(this.target);

  final PlanDownloadTarget target;
}

/// «Дозаполнить» в sheet — S9 первого документа с «НУЖНЫ ДАННЫЕ».
final class PlanFillMissingTapped extends PlanEvent {
  const PlanFillMissingTapped();
}

/// «Добавить спецблок» / «Добавить другой спецблок» после разделов и на П9
/// (AG-0051, D85) — шит «Что ещё можно сделать».
final class PlanAddBlockTapped extends PlanEvent {
  const PlanAddBlockTapped();
}

/// Выбрана строка шита «Что ещё можно сделать» (D74, D85): «не начат» —
/// вопросы блока, «закрыт» — «Пройти заново».
final class PlanBlockTapped extends PlanEvent {
  const PlanBlockTapped(this.blockId);

  final String blockId;
}

/// «Перейти к блоку «…»» у шага (`go_to_block`, D74).
final class PlanGoToBlockTapped extends PlanEvent {
  const PlanGoToBlockTapped(this.link);

  final PlanBlockLink link;
}

/// Кнопка шага-отметки (`PlanStep.ask`, D89) — S7 блока с вопросами
/// «по кнопке».
final class PlanStepAskTapped extends PlanEvent {
  const PlanStepAskTapped(this.ask);

  final PlanStepAsk ask;
}

/// «Сначала подать жалобы» в предупреждении блока (К-10, D83) — прокрутка
/// к основному шагу [planNumber] с жалобой.
final class PlanFirstComplaintsTapped extends PlanEvent {
  const PlanFirstComplaintsTapped(this.planNumber);

  final int planNumber;

  @override
  List<Object?> get props => [planNumber];
}

/// Тап по строке PDF-инструкции [guideId] (D83): нет файла или не скачалось —
/// скачать, скачан — открыть системным просмотром; скачивается — ничего.
final class PlanGuideTapped extends PlanEvent {
  const PlanGuideTapped(this.guideId);

  final String guideId;

  @override
  List<Object?> get props => [guideId];
}

/// План показан или перечитан — проверить, какие PDF шагов уже лежат
/// на устройстве («Скачано» с первого кадра после проверки). Шлёт сам блок.
final class PlanGuidesCheckRequested extends PlanEvent {
  const PlanGuidesCheckRequested();
}

/// Тап по шапке раздела блока — свернуть или раскрыть (AG-0044).
final class PlanBlockSectionToggled extends PlanEvent {
  const PlanBlockSectionToggled(this.blockId);

  final String blockId;

  @override
  List<Object?> get props => [blockId];
}
