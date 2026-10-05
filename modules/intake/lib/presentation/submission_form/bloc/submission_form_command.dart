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
