import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/shared/intake_step_scaffold.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:intake/router/intake_step_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.4 — производство и долг (SPEC §3). Состав полей следует статусу.
///
/// Начальник ОСП с «Не знаю» стоит своей строкой, а не парой с приставом,
/// как в макете: рядом со ссылкой поле из пары не помещается на 360
/// (⏳ дизайнеру на сверку). ОСП — поле-заглушка до справочника.
class EnforcementView extends StatefulWidget {
  const EnforcementView({required this.router, super.key});

  final IntakeStepRouter router;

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

  void _onChanged(EnforcementField field, String text) =>
      add(EnforcementTextChangedEvent(field, text));

  /// Смена статуса стирает ввод скрытых полей и в форме, и в самих полях:
  /// иначе поле, появившись снова, показало бы стёртое.
  void _selectStatus(EnforcementStatus status) {
    final next = context.read<EnforcementBloc>().state.form.withStatus(status);
    for (final field in EnforcementField.values) {
      if (next.textOf(field).isEmpty) _controllers[field]?.clear();
    }

    add(EnforcementStatusChangedEvent(status));
  }

  void _setOspHeadUnknown({required bool isUnknown}) {
    if (isUnknown) _controllers[EnforcementField.ospHeadName]?.clear();
    add(EnforcementOspHeadUnknownChangedEvent(isUnknown: isUnknown));
  }

  void _pickOsp() {
    // TODO(AG-0010): справочник ОСП — источник данных не выбран (SPEC §7.1,
    // docs/followups.md). До него нажатие ничего не делает, ОСП
    // не собирается, и документы в ОСП уходят в `missingFields`.
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final router = widget.router;
    final statusLabels = <String>[
      locale.intakeEnforcementStatusActive,
      locale.intakeEnforcementStatusNotOpened,
      locale.intakeEnforcementStatusClosed,
    ];
    final answers = <(YesNoUnknown, String)>[
      (YesNoUnknown.yes, locale.intakeAnswerYes),
      (YesNoUnknown.no, locale.intakeAnswerNo),
      (YesNoUnknown.unknown, locale.intakeAnswerUnknown),
    ];

    return UiCommandsConsumer<EnforcementBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        router: router,
        keys: _keys,
      ),
      child: BlocBuilder<EnforcementBloc, EnforcementState>(
        builder: (context, state) {
          final form = state.form;

          return IntakeStepScaffold(
            step: IntakeStep.enforcement,
            title: locale.intakeEnforcementTitle,
            onBack: () => router.goBack(context),
            actionLabel: locale.intakeNext,
            onAction: () => add(const EnforcementSubmittedEvent()),
            isSaving: state.isSaving,
            children: <Widget>[
              SegmentedTabs(
                items: statusLabels,
                selectedIndex: EnforcementForm.statuses.indexOf(form.status),
                onChanged: (index) =>
                    _selectStatus(EnforcementForm.statuses[index]),
              ),
              if (form.showsProceedings)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: AlgLayout.numberFieldFlex,
                      child: IntakeTextField(
                        key: _keys.of(EnforcementField.number),
                        controller: _controllerOf(EnforcementField.number),
                        label: locale.intakeEnforcementNumberLabel,
                        onChanged: (text) =>
                            _onChanged(EnforcementField.number, text),
                      ),
                    ),
                    const SizedBox(width: AlgLayout.twoUpGap),
                    Expanded(
                      flex: AlgLayout.dateFieldFlex,
                      child: DateField(
                        key: _keys.of(EnforcementField.openedAt),
                        controller: _controllerOf(EnforcementField.openedAt),
                        label: locale.intakeEnforcementOpenedAtLabel,
                        textInputAction: TextInputAction.next,
                        errorText: state
                            .errorOf(EnforcementField.openedAt)
                            ?.textOf(locale),
                        onChanged: (text) =>
                            _onChanged(EnforcementField.openedAt, text),
                      ),
                    ),
                  ],
                ),
              if (form.showsClosedAt)
                DateField(
                  key: _keys.of(EnforcementField.closedAt),
                  controller: _controllerOf(EnforcementField.closedAt),
                  label: locale.intakeEnforcementClosedAtLabel,
                  textInputAction: TextInputAction.next,
                  errorText: state
                      .errorOf(EnforcementField.closedAt)
                      ?.textOf(locale),
                  onChanged: (text) =>
                      _onChanged(EnforcementField.closedAt, text),
                ),
              PickerField(
                label: locale.intakeEnforcementOspLabel,
                icon: AlgIcons.location,
                hint: locale.intakeEnforcementOspHint,
                value: form.ospName,
                caption: form.ospAddress,
                onTap: _pickOsp,
              ),
              if (form.showsProceedings) ...<Widget>[
                IntakeTextField(
                  key: _keys.of(EnforcementField.bailiffName),
                  controller: _controllerOf(EnforcementField.bailiffName),
                  label: locale.intakeEnforcementBailiffLabel,
                  keyboardType: TextInputType.name,
                  onChanged: (text) =>
                      _onChanged(EnforcementField.bailiffName, text),
                ),
                UnknownAnswerField(
                  key: _keys.of(EnforcementField.ospHeadName),
                  label: locale.intakeEnforcementOspHeadLabel,
                  isUnknown: form.isOspHeadNameUnknown,
                  onUnknownTap: () => _setOspHeadUnknown(isUnknown: true),
                  onEnterTap: () => _setOspHeadUnknown(isUnknown: false),
                  field: IntakeTextField(
                    controller: _controllerOf(EnforcementField.ospHeadName),
                    keyboardType: TextInputType.name,
                    onChanged: (text) =>
                        _onChanged(EnforcementField.ospHeadName, text),
                  ),
                ),
              ],
              SectionCaps(title: locale.intakeEnforcementDebtCaps),
              Column(
                key: _keys.of(EnforcementField.debtAmount),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  FieldLabel(locale.intakeEnforcementDebtAmountLabel),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: AmountField(
                          controller: _controllerOf(
                            EnforcementField.debtAmount,
                          ),
                          textInputAction: TextInputAction.done,
                          errorText: state
                              .errorOf(EnforcementField.debtAmount)
                              ?.textOf(locale),
                          onChanged: (text) =>
                              _onChanged(EnforcementField.debtAmount, text),
                        ),
                      ),
                      const SizedBox(width: AlgLayout.twoUpGap),
                      // По центру коробки поля, а не всей колонки: ошибка
                      // под суммой вкладки не сдвигает.
                      SizedBox(
                        height: AppTextField.defaultHeight,
                        child: Center(
                          child: SegmentedTabs(
                            items: <String>[
                              locale.intakeEnforcementDebtExact,
                              locale.intakeEnforcementDebtApproximate,
                            ],
                            selectedIndex: form.isDebtApproximate ? 1 : 0,
                            onChanged: (index) => add(
                              EnforcementDebtApproximateChangedEvent(
                                isApproximate: index == 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    locale.intakeEnforcementCalcOrderQuestion,
                    style: AlgTypography.label.copyWith(
                      color: context.alg.onSurface,
                    ),
                  ),
                  const SizedBox(height: FieldLabel.gap),
                  IntakeChoiceChips<YesNoUnknown>(
                    options: answers,
                    selected: form.hasCalcOrder,
                    onSelected: (answer) =>
                        add(EnforcementCalcOrderChangedEvent(answer)),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
