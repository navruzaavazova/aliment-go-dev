part of 'submission_form_bloc.dart';

sealed class SubmissionFormCommand extends UiCommand {
  const SubmissionFormCommand();
}

/// «Сохранить» с ошибками — прокрутить к первому полю с ошибкой.
final class SubmissionFormScrollToFieldCommand extends SubmissionFormCommand {
  const SubmissionFormScrollToFieldCommand(this.field);

  final SubmissionField field;
}

/// Спросить «Удалить подачу?».
final class SubmissionFormConfirmDeleteCommand extends SubmissionFormCommand {
  const SubmissionFormConfirmDeleteCommand();
}

/// Форма закончена — закрыть с итогом.
final class SubmissionFormFinishCommand extends SubmissionFormCommand {
  const SubmissionFormFinishCommand(this.result);

  final SubmissionFormResult result;
}

/// «Назад» — закрыть без итога: ничего не сохранено.
final class SubmissionFormCloseCommand extends SubmissionFormCommand {
  const SubmissionFormCloseCommand();
}

/// Подача не записалась в дело (план или «Мои подачи»). [canRetry] — сеть или `5xx`: тост
/// с «Повторить»; `false` — `422` не по полям формы, повторять нечего.
final class SubmissionFormSaveFailedToast extends SubmissionFormCommand {
  const SubmissionFormSaveFailedToast({required this.canRetry});

  final bool canRetry;
}

/// Удаление подачи из «Мои подачи» не прошло: сеть или `5xx` — тост
/// с «Повторить», форма на месте.
final class SubmissionFormDeleteFailedToast extends SubmissionFormCommand {
  const SubmissionFormDeleteFailedToast();
}
