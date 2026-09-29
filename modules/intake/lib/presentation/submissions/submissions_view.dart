import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.5 · пусто (SPEC §3): `EmptyState search` по центру; липкая кнопка
/// оболочки — «Ничего не подавали — к ситуации». Список подач — отдельная
/// задача: с ним кнопка станет «К описанию ситуации».
class SubmissionsView extends StatelessWidget {
  const SubmissionsView({super.key});

  /// Полей на шаге нет — прокручивать к ошибке некуда.
  static final IntakeFieldKeys _noFields = IntakeFieldKeys();

  /// Подачи есть — пока всегда нет: списка ещё нет.
  static const bool _hasSubmissions = false;

  void _addSubmission() {
    // TODO(AG-0010): форма подачи и список подач (SPEC §7.4,
    // docs/followups.md). У `EmptyState` действие обязательно, поэтому
    // кнопка есть, но пока ничего не открывает.
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<SubmissionsBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        step: IntakeStep.submissions,
        keys: _noFields,
      ),
      child: BlocBuilder<SubmissionsBloc, SubmissionsState>(
        builder: (context, state) => IntakeStepChromeReporter(
          step: IntakeStep.submissions,
          isSaving: state.isSaving,
          action: _hasSubmissions
              ? IntakeAction.toSituation
              : IntakeAction.toSituationEmpty,
          onSubmit: () => context.read<SubmissionsBloc>().add(
            const SubmissionsSubmittedEvent(),
          ),
          child: IntakeStepBody(
            isCentered: true,
            children: <Widget>[
              EmptyState(
                title: locale.intakeSubmissionsEmptyTitle,
                text: locale.intakeSubmissionsEmptyText,
                actionLabel: locale.intakeSubmissionsAdd,
                onAction: _addSubmission,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
