import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/shared/intake_step_scaffold.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:intake/router/intake_step_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.5 · пусто (SPEC §3): `EmptyState search` по центру и липкая кнопка
/// «Ничего не подавали — к ситуации». Список подач — отдельная задача.
class SubmissionsView extends StatelessWidget {
  const SubmissionsView({required this.router, super.key});

  final IntakeStepRouter router;

  /// Полей на шаге нет — прокручивать к ошибке некуда.
  static final IntakeFieldKeys _noFields = IntakeFieldKeys();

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
        router: router,
        keys: _noFields,
      ),
      child: BlocBuilder<SubmissionsBloc, SubmissionsState>(
        builder: (context, state) => IntakeStepScaffold(
          step: IntakeStep.submissions,
          title: locale.intakeSubmissionsTitle,
          onBack: () => router.goBack(context),
          actionLabel: locale.intakeSubmissionsSkip,
          onAction: () => context.read<SubmissionsBloc>().add(
            const SubmissionsSubmittedEvent(),
          ),
          isSaving: state.isSaving,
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
    );
  }
}
