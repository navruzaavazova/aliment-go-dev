import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/status/bloc/status_bloc.dart';
import 'package:intake/presentation/status/status_form.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Шаг «Исполнительное производство» (D73): по центру экрана — иллюстрация
/// с вопросом и пояснением (`StepHero`), под ней три чипа статуса
/// и «Проверить в базе ФССП» — банк данных исполнительных производств, адрес
/// из инструкции клиента. Вопрос и пояснение — черновики (⏳ Q55).
class StatusView extends StatefulWidget {
  const StatusView({required this.router, required this.links, super.key});

  final IntakeFlowRouter router;
  final IntakeLinks links;

  @override
  State<StatusView> createState() => _StatusViewState();
}

class _StatusViewState extends State<StatusView>
    with AddEventStateful<StatusView, StatusBloc, StatusEvent> {
  final IntakeFieldKeys _keys = IntakeFieldKeys();

  Future<void> _confirmChange() async {
    final isConfirmed = await widget.router.confirmStatusChange(context);
    if (!mounted) return;

    add(StatusChangeAnsweredEvent(isConfirmed: isConfirmed));
  }

  void _onCommand(BuildContext context, IntakeStepCommand command) {
    if (command is IntakeConfirmStatusChangeCommand) {
      unawaited(_confirmChange());

      return;
    }

    handleIntakeStepCommand(
      context,
      command,
      step: IntakeStep.status,
      keys: _keys,
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    String labelOf(EnforcementStatus status) => switch (status) {
      EnforcementStatus.active => locale.intakeEnforcementStatusActive,
      EnforcementStatus.notOpened => locale.intakeEnforcementStatusNotOpened,
      EnforcementStatus.closed => locale.intakeEnforcementStatusClosed,
      // Чипа «не знаю» нет (`StatusForm.statuses`).
      EnforcementStatus.unknown => locale.intakeAnswerUnknown,
    };

    return UiCommandsConsumer<StatusBloc, IntakeStepCommand>(
      listener: _onCommand,
      child: BlocBuilder<StatusBloc, StatusState>(
        builder: (context, state) {
          final error = state.errorOf(StatusField.status);

          return IntakeStepChromeReporter(
            step: IntakeStep.status,
            isSaving: state.isSaving,
            onSubmit: () => add(const StatusSubmittedEvent()),
            child: IntakeStepBody(
              isCentered: true,
              children: <Widget>[
                StepHero(
                  icon: AlgIcons.gavel,
                  title: locale.intakeStatusQuestion,
                  text: locale.intakeStatusExplanation,
                ),
                Column(
                  key: _keys.of(StatusField.status),
                  children: <Widget>[
                    IntakeChoiceChips<EnforcementStatus>(
                      alignment: WrapAlignment.center,
                      options: <(EnforcementStatus, String)>[
                        for (final status in StatusForm.statuses)
                          (status, labelOf(status)),
                      ],
                      selected: state.form.status,
                      onSelected: (status) => add(StatusSelectedEvent(status)),
                    ),
                    if (error != null) IntakeBlockError(error),
                  ],
                ),
                Center(
                  child: TextLink(
                    label: locale.intakeStatusFsspLink,
                    icon: AlgIcons.openInNew,
                    onTap: () => unawaited(widget.links.openFsspDatabase()),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
