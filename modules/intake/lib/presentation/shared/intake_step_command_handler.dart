import 'dart:async';

import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/router/intake_step_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Команды шага — одинаково на всех пяти шагах: прокрутка к ошибке, переход
/// дальше, тост «Не удалось сохранить черновик». Выход к ситуации и тост
/// «Нет сети» — только с S4.5.
///
/// Тост, а не ошибка у поля: у сбоя записи нет своего поля, а экран должен
/// остаться с введённым. Иконка `error` — как «сервер не ответил» на входе.
void handleIntakeStepCommand(
  BuildContext context,
  IntakeStepCommand command, {
  required IntakeStepRouter router,
  required IntakeFieldKeys keys,
}) {
  switch (command) {
    case IntakeScrollToFieldCommand(:final field):
      unawaited(keys.reveal(context, field));
    case IntakeStepSavedCommand():
      router.goNext(context);
    case IntakeFinishedCommand(:final caseId, :final caseTitle):
      router.openSituation(context, caseId: caseId, caseTitle: caseTitle);
    case IntakeNotSentCommand(isNoConnection: true):
      Toast(
        icon: AlgIcons.cloudOff,
        text: context.locale.commonNoConnection,
      ).show(context);
    case IntakeNotSentCommand(isNoConnection: false):
      Toast(
        icon: AlgIcons.error,
        text: context.locale.commonSomethingWentWrong,
      ).show(context);
    case IntakeDraftNotSavedCommand():
      Toast(
        icon: AlgIcons.error,
        text: context.locale.intakeDraftNotSaved,
      ).show(context);
  }
}
