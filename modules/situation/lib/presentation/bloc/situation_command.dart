part of 'situation_bloc.dart';

sealed class SituationCommand extends UiCommand {
  const SituationCommand();
}

/// Поставить текст в поле на входе: черновик или строка «Неверно: …» (D58, D72).
/// Контроллер поля живёт во view — блок только говорит, что в нём должно быть.
final class SituationSetTextCommand extends SituationCommand {
  const SituationSetTextCommand(this.text);

  final String text;
}

/// Ход запущен или уже шёл — к ожиданию (S6) по ходу [turnId].
final class SituationOpenTurnCommand extends SituationCommand {
  const SituationOpenTurnCommand({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;
}

/// Сессии нет — стена аккаунта (S5-guest).
final class SituationShowAccountWallCommand extends SituationCommand {
  const SituationShowAccountWallCommand();
}

/// Тост «Нет сети» — текст на месте, можно повторить.
final class SituationNoConnectionCommand extends SituationCommand {
  const SituationNoConnectionCommand();
}

/// Тост «Что-то пошло не так» — сервер не ответил или не принял запрос
/// (в том числе `422`: при проверке на экране его быть не должно).
final class SituationSomethingWentWrongCommand extends SituationCommand {
  const SituationSomethingWentWrongCommand();
}

/// Дело завершили на другом устройстве (`409 case_archived`, Д-112):
/// тост и к делу [caseId] — оно откроется только для чтения. Черновик S5
/// остаётся.
final class SituationCaseArchivedCommand extends SituationCommand {
  const SituationCaseArchivedCommand(this.caseId);

  final String caseId;
}
