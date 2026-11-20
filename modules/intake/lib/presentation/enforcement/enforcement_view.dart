import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/closing_section.dart';
import 'package:intake/presentation/enforcement/widgets/debt_section.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/enforcement/widgets/known_info_section.dart';
import 'package:intake/presentation/enforcement/widgets/osp_section.dart';
import 'package:intake/presentation/enforcement/widgets/proceeding_section.dart';
import 'package:intake/presentation/enforcement/widgets/writ_delivery_section.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.4 — производство и долг (SPEC §3, макет AG-0024); при «не возбуждено» —
/// «Подача листа» (D73). Статус выбран на шаге 1, тело собирается из секций
/// по нему:
/// - «Возбуждено» — производство, ОСП, долг;
/// - «Окончено» — производство с датой окончания, ОСП, долг, вопросы
///   окончания;
/// - «Не возбуждено» — «Подача листа» по ответу о листе с шага 1 (D84):
///   «да» — способ и дата; «нет» — «Найдите ОСП…» клиента, ОСП
///   с начальником и «Что известно о работе и имуществе». Долга нет.
///
/// В ветках «Не возбуждено» и «Окончено» S4.4 — последний шаг анкеты:
/// кнопка — «К описанию ситуации».
class EnforcementView extends StatefulWidget {
  const EnforcementView({required this.router, required this.links, super.key});

  final IntakeFlowRouter router;

  /// Внешние переходы — база ФССП, поиск ОСП и сайт управления региона.
  final IntakeLinks links;

  @override
  State<EnforcementView> createState() => _EnforcementViewState();
}

class _EnforcementViewState extends State<EnforcementView>
    with AddEventStateful<EnforcementView, EnforcementBloc, EnforcementEvent> {
  final IntakeFieldKeys _keys = IntakeFieldKeys();
  final Map<EnforcementField, TextEditingController> _controllers =
      <EnforcementField, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerOf(EnforcementField field) =>
      _controllers.putIfAbsent(
        field,
        () => TextEditingController(
          text: context.read<EnforcementBloc>().state.form.textOf(field),
        ),
      );

  Future<void> _pickRegion(String? currentCode) async {
    final code = await widget.router.pickRegion(
      context,
      currentCode: currentCode,
    );
    if (!mounted || code == null) return;

    add(EnforcementRegionChangedEvent(code));
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<EnforcementBloc, IntakeStepCommand>(
        listener: (context, command) => handleIntakeStepCommand(
          context,
          command,
          step: IntakeStep.enforcement,
          keys: _keys,
        ),
        child: BlocBuilder<EnforcementBloc, EnforcementState>(
          builder: (context, state) {
            final locale = context.locale;
            final form = state.form;
            final fields = EnforcementFields(
              keys: _keys,
              state: state,
              controllerOf: _controllerOf,
              clear: (field) => _controllers[field]?.clear(),
              add: add,
            );
            // Начальник ОСП в «Подаче листа» — в секции отдела: производства
            // там нет (SPEC AG-0048 §4).
            final osp = OspSection(
              fields: fields,
              links: widget.links,
              onPickRegion: () => _pickRegion(form.region),
              showsHead: form.showsOspSearch,
            );
            final debt = DebtSection(fields: fields);

            return IntakeStepChromeReporter(
              step: IntakeStep.enforcement,
              isSaving: state.isSaving,
              action: form.status == EnforcementStatus.active
                  ? IntakeAction.next
                  : IntakeAction.toSituation,
              onSubmit: () => add(const EnforcementSubmittedEvent()),
              child: IntakeStepBody(
                children: switch (form.status) {
                  EnforcementStatus.notOpened when form.showsWritReceipt =>
                    <Widget>[WritDeliverySection(fields: fields)],
                  EnforcementStatus.notOpened => <Widget>[
                    InfoBanner(
                      icon: AlgIcons.info,
                      text: locale.intakeWritFindOsp,
                      actionLabel: locale.intakeWritFindOspAction,
                      onAction: () => unawaited(widget.links.openOspSearch()),
                    ),
                    osp,
                    KnownInfoSection(fields: fields),
                  ],
                  EnforcementStatus.closed => <Widget>[
                    ProceedingSection(fields: fields, links: widget.links),
                    osp,
                    debt,
                    ClosingSection(fields: fields),
                  ],
                  EnforcementStatus.active ||
                  EnforcementStatus.unknown => <Widget>[
                    ProceedingSection(fields: fields, links: widget.links),
                    osp,
                    debt,
                  ],
                },
              ),
            );
          },
        ),
      );
}
