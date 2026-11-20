import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:ui_kit/ui_kit.dart';

/// Команды шага — одинаково на всех шагах: прокрутка к ошибке, переход
/// дальше, тост «Не удалось сохранить черновик». Выход к ситуации — только
/// с S4.5. Куда вести, решает анкета (`IntakeFlowBloc`), а не шаг.
///
/// Тост, а не ошибка у поля: у сбоя записи нет своего поля, а экран должен
/// остаться с введённым. Иконка `error` — как «сервер не ответил» на входе.
void handleIntakeStepCommand(
  BuildContext context,
  IntakeStepCommand command, {
  required IntakeStep step,
  required IntakeFieldKeys keys,
}) {
  switch (command) {
    case IntakeScrollToFieldCommand(:final field):
      unawaited(keys.reveal(context, field));
    case IntakeStepSavedCommand():
      context.read<IntakeFlowBloc>().add(IntakeStepSavedEvent(step));
    case IntakeFinishedCommand():
      context.read<IntakeFlowBloc>().add(const IntakeFinishedEvent());
    // Диалоги шага статуса — через его роутер, у общего обработчика роутера
    // нет.
    case IntakeConfirmStatusChangeCommand() ||
        IntakeConfirmWritAnswerChangeCommand():
      break;
    case IntakeDraftNotSavedCommand():
      Toast(
        icon: AlgIcons.error,
        text: context.locale.intakeDraftNotSaved,
      ).show(context);
  }
}
