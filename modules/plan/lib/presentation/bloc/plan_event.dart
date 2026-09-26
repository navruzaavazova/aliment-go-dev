part of 'plan_bloc.dart';

sealed class PlanEvent extends BaseEvent {
  const PlanEvent();
}

/// Загрузить итог хода: экран открыт или «Повторить» на ошибке.
final class PlanRequested extends PlanEvent {
  const PlanRequested();
}

/// «Назад» в шапке, системная «назад», «Вернуться к делу» на ошибке.
final class PlanBackTapped extends PlanEvent {
  const PlanBackTapped();
}

/// Тап по строке документа — S9.
final class PlanDocumentTapped extends PlanEvent {
  const PlanDocumentTapped(this.templateId);

  final String templateId;
}

/// «Изменить ответ» на S8-stop — S5 с прошлым текстом.
final class PlanEditAnswerTapped extends PlanEvent {
  const PlanEditAnswerTapped();
}

/// «Как найти юриста» на S8-stop (⏳ Q40).
final class PlanFindLawyerTapped extends PlanEvent {
  const PlanFindLawyerTapped();
}

/// Кнопка, поведение которой — в другой задаче.
final class PlanStubTapped extends PlanEvent {
  const PlanStubTapped(this.action);

  final PlanStubAction action;
}

/// Заглушки S8 и задачи, где они оживут.
enum PlanStubAction {
  downloadDocument('AG-0016'),
  downloadAll('AG-0016'),
  situationChanged('AG-0017'),
  assumptionWrong('AG-0017');

  const PlanStubAction(this.task);

  final String task;
}
