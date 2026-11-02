import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:ui_kit/ui_kit.dart';

/// ЗАДОЛЖЕННОСТЬ на S4.4 — при любом статусе: сумма (обязательна, ответ
/// клиента 17; 0 — «долга нет»), период «С» · «По» с «По сегодня»
/// и ветка постановления о расчёте — только в производстве: при «не
/// возбуждено» расчёта ещё нет (D73).
class DebtSection extends StatelessWidget {
  const DebtSection({required this.fields, super.key});

  final EnforcementFields fields;

  /// «По сегодня» стирает «По» и в форме, и в поле.
  void _setPeriodToToday({required bool isToToday}) {
    fields
      ..clear(EnforcementField.debtPeriodTo)
      ..add(EnforcementPeriodToTodayChangedEvent(isToToday: isToToday));
  }

  /// Ответ о постановлении стирает ввод скрытой ветки и в поле даты.
  void _selectCalcOrder(YesNoUnknown answer) {
    if (answer != YesNoUnknown.yes) fields.clear(EnforcementField.calcDate);
    fields.add(EnforcementCalcOrderChangedEvent(answer));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = fields.form;
    final answers = <(YesNoUnknown, String)>[
      (YesNoUnknown.yes, locale.intakeAnswerYes),
      (YesNoUnknown.no, locale.intakeAnswerNo),
      (YesNoUnknown.unknown, locale.intakeAnswerUnknown),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionCaps(title: locale.intakeEnforcementDebtCaps),
        Column(
          key: fields.keyOf(EnforcementField.debtAmount),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FieldLabel(locale.intakeEnforcementDebtAmountLabel),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: AmountField(
                    controller: fields.controllerOf(
                      EnforcementField.debtAmount,
                    ),
                    textInputAction: TextInputAction.next,
                    errorText: fields.errorTextOf(
                      EnforcementField.debtAmount,
                      locale,
                    ),
                    onChanged: (text) =>
                        fields.onChanged(EnforcementField.debtAmount, text),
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
                      onChanged: (index) => fields.add(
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
        IntakeQuestion(
          title: locale.intakeEnforcementDebtPeriodLabel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: DateField(
                      key: fields.keyOf(EnforcementField.debtPeriodFrom),
                      controller: fields.controllerOf(
                        EnforcementField.debtPeriodFrom,
                      ),
                      label: locale.intakeEnforcementDebtPeriodFromLabel,
                      textInputAction: TextInputAction.next,
                      errorText: fields.errorTextOf(
                        EnforcementField.debtPeriodFrom,
                        locale,
                      ),
                      onChanged: (text) => fields.onChanged(
                        EnforcementField.debtPeriodFrom,
                        text,
                      ),
                    ),
                  ),
                  const SizedBox(width: AlgLayout.twoUpGap),
                  Expanded(
                    child: DateField(
                      key: fields.keyOf(EnforcementField.debtPeriodTo),
                      controller: fields.controllerOf(
                        EnforcementField.debtPeriodTo,
                      ),
                      label: locale.intakeEnforcementDebtPeriodToLabel,
                      hint: form.isDebtPeriodToToday
                          ? locale.intakeEnforcementDebtPeriodTodayHint
                          : null,
                      enabled: !form.isDebtPeriodToToday,
                      textInputAction: TextInputAction.done,
                      errorText: fields.errorTextOf(
                        EnforcementField.debtPeriodTo,
                        locale,
                      ),
                      onChanged: (text) =>
                          fields.onChanged(EnforcementField.debtPeriodTo, text),
                    ),
                  ),
                ],
              ),
              _SwitchRow(
                label: locale.intakeEnforcementDebtPeriodToToday,
                value: form.isDebtPeriodToToday,
                onChanged: (value) => _setPeriodToToday(isToToday: value),
              ),
            ],
          ),
        ),
        if (form.showsCalcOrder)
          IntakeQuestion(
            title: locale.intakeEnforcementCalcOrderQuestion,
            child: IntakeChoiceChips<YesNoUnknown>(
              options: answers,
              selected: form.hasCalcOrder,
              onSelected: _selectCalcOrder,
            ),
          ),
        if (form.showsCalcDate)
          FollowUpBlock(
            key: fields.keyOf(EnforcementField.calcDate),
            title: locale.intakeEnforcementCalcDateQuestion,
            child: DateField(
              controller: fields.controllerOf(EnforcementField.calcDate),
              label: locale.intakeEnforcementCalcDateLabel,
              textInputAction: TextInputAction.done,
              errorText: fields.errorTextOf(EnforcementField.calcDate, locale),
              onChanged: (text) =>
                  fields.onChanged(EnforcementField.calcDate, text),
            ),
          ),
        if (form.showsCalcRequested)
          FollowUpBlock(
            title: locale.intakeEnforcementCalcRequestedQuestion,
            // «Не знаю» у этого вопроса клиент не предлагает.
            child: IntakeChoiceChips<YesNoUnknown>(
              options: answers.take(2).toList(),
              selected: form.calcRequested,
              onSelected: (answer) =>
                  fields.add(EnforcementCalcRequestedChangedEvent(answer)),
            ),
          ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}

/// Строка с переключателем: подпись слева, `AppSwitch` справа, нажимается
/// вся строка высотой не меньше [AlgShapes.minTouch].
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: AlgTypography.row.copyWith(color: context.alg.onSurface),
              ),
            ),
            const SizedBox(width: AlgLayout.twoUpGap),
            AppSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    ),
  );
}
