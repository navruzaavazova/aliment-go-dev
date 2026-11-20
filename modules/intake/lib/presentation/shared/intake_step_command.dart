import 'package:common_base/bloc.dart';

/// Команды шага анкеты виду — общие для S4.1–S4.6.
sealed class IntakeStepCommand extends UiCommand {
  const IntakeStepCommand();
}

/// «Дальше» с ошибками — прокрутить к первому незаполненному полю (SPEC §4).
final class IntakeScrollToFieldCommand extends IntakeStepCommand {
  const IntakeScrollToFieldCommand(this.field);

  final Object field;
}

/// Шаг сохранён — дальше по анкете.
final class IntakeStepSavedCommand extends IntakeStepCommand {
  const IntakeStepSavedCommand();
}

/// Анкета пройдена — к ситуации (S5). Дело может быть ещё не создано:
/// его создаст S5 (D51).
final class IntakeFinishedCommand extends IntakeStepCommand {
  const IntakeFinishedCommand();
}

/// Шаг статуса: смена статуса в заполненной анкете — диалог подтверждения
/// (D73). Показывает его вид шага статуса через роутер.
final class IntakeConfirmStatusChangeCommand extends IntakeStepCommand {
  const IntakeConfirmStatusChangeCommand();
}

/// Шаг статуса: смена ответа о листе, когда после шага 1 что-то пройдено, —
/// диалог «Сменить ответ?» (D84). Показывает его вид шага статуса через
/// роутер.
final class IntakeConfirmWritAnswerChangeCommand extends IntakeStepCommand {
  const IntakeConfirmWritAnswerChangeCommand();
}

/// Черновик не записался — тост «Не удалось сохранить черновик» (SPEC §5).
final class IntakeDraftNotSavedCommand extends IntakeStepCommand {
  const IntakeDraftNotSavedCommand();
}
