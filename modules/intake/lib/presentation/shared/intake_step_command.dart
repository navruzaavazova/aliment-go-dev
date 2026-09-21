import 'package:common_base/bloc.dart';

/// Команды шага анкеты виду — общие для S4.1–S4.5.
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

/// Анкета пройдена и ушла на сервер — к ситуации (S5) по делу [caseId] (D50).
final class IntakeFinishedCommand extends IntakeStepCommand {
  const IntakeFinishedCommand({required this.caseId, this.caseTitle});

  final String caseId;

  /// Имя дела для подзаголовка S5; `null` — подзаголовка нет.
  final String? caseTitle;
}

/// Анкета сохранена, но не ушла на сервер — тост «Нет сети», человек
/// остаётся на S4.5 (D50).
final class IntakeNotSentCommand extends IntakeStepCommand {
  const IntakeNotSentCommand();
}

/// Черновик не записался — тост «Не удалось сохранить черновик» (SPEC §5).
final class IntakeDraftNotSavedCommand extends IntakeStepCommand {
  const IntakeDraftNotSavedCommand();
}
