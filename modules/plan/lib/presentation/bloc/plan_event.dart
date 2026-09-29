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

/// Кнопка, поведение которой — в другой задаче.
final class PlanStubTapped extends PlanEvent {
  const PlanStubTapped(this.action);

  final PlanStubAction action;
}

/// Заглушки S8.
enum PlanStubAction {
  situationChanged('—'),
  assumptionWrong('—');

  const PlanStubAction(this.task);

  final String task;
}
