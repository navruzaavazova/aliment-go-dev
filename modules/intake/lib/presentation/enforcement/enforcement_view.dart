import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.4 — производство и долг (SPEC §3, макет AG-0024). Состав полей
/// следует статусу и ответу о постановлении о расчёте.
///
/// Начальник ОСП с «Не знаю» стоит своей строкой, а не парой с приставом,
/// как в макете: рядом со ссылкой поле из пары не помещается на 360
/// (⏳ дизайнеру на сверку). Группа ОСП: регион из списка субъектов
/// (обязателен, D67), под ним мини-инструкция клиента с «Открыть сайт»
/// управления региона (без региона — без кнопки), и два необязательных поля
/// ручного ввода — отдел из справочника, как в макете, не делаем (⏳ Q13,
/// D55). «Проверить в базе ФССП» под вопросом о проверке открывает банк
/// данных исполнительных производств — адрес из инструкции клиента (AG-0025).
class EnforcementView extends StatefulWidget {
  const EnforcementView({required this.router, required this.links, super.key});

  final IntakeFlowRouter router;

  /// Внешние переходы — база ФССП и сайт управления региона.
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

  /// «По сегодня» стирает «По» и в форме, и в поле.
  void _setPeriodToToday({required bool isToToday}) {
    _controllers[EnforcementField.debtPeriodTo]?.clear();
    add(EnforcementPeriodToTodayChangedEvent(isToToday: isToToday));
  }

  /// Ответ о постановлении стирает ввод скрытой ветки и в поле даты.
  void _selectCalcOrder(YesNoUnknown answer) {
    if (answer != YesNoUnknown.yes) {
      _controllers[EnforcementField.calcDate]?.clear();
    }
    add(EnforcementCalcOrderChangedEvent(answer));
  }

  Future<void> _pickRegion(String? currentCode) async {
    final code = await widget.router.pickRegion(
      context,
      currentCode: currentCode,
    );
    if (!mounted || code == null) return;

    add(EnforcementRegionChangedEvent(code));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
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
    // «Не знаю» у этих вопросов клиент не предлагает.
    final yesNo = answers.take(2).toList();

    return UiCommandsConsumer<EnforcementBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        step: IntakeStep.enforcement,
        keys: _keys,
      ),
      child: BlocBuilder<EnforcementBloc, EnforcementState>(
        builder: (context, state) {
          final form = state.form;

          return IntakeStepChromeReporter(
            step: IntakeStep.enforcement,
            isSaving: state.isSaving,
            onSubmit: () => add(const EnforcementSubmittedEvent()),
            child: IntakeStepBody(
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
                if (form.showsFsspCheck)
                  IntakeQuestion(
                    title: locale.intakeEnforcementFsspQuestion,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        IntakeChoiceChips<YesNoUnknown>(
                          options: yesNo,
                          selected: form.inFsspDatabase,
                          onSelected: (answer) =>
                              add(EnforcementFsspCheckedChangedEvent(answer)),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextLink(
                            label: locale.intakeEnforcementFsspLink,
                            icon: AlgIcons.openInNew,
                            textAlign: TextAlign.start,
                            onTap: () =>
                                unawaited(widget.links.openFsspDatabase()),
                          ),
                        ),
                      ],
                    ),
                  ),
                SectionCaps(title: locale.intakeEnforcementOspCaps),
                Column(
                  key: _keys.of(EnforcementField.region),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _RegionField(
                      code: form.region,
                      onTap: () => _pickRegion(form.region),
                      onClear: () =>
                          add(const EnforcementRegionChangedEvent(null)),
                    ),
                    if (state.errorOf(EnforcementField.region)
                        case final error?)
                      IntakeBlockError(error),
                  ],
                ),
                InfoBanner(
                  icon: AlgIcons.info,
                  text: locale.intakeEnforcementOspBanner,
                  actionLabel: form.regionSite == null
                      ? null
                      : locale.intakeEnforcementOspOpenSite,
                  onAction: switch (form.regionSite) {
                    final site? => () => unawaited(
                      widget.links.openRegionSite(site),
                    ),
                    null => null,
                  },
                ),
                IntakeTextField(
                  key: _keys.of(EnforcementField.ospName),
                  controller: _controllerOf(EnforcementField.ospName),
                  label: locale.intakeEnforcementOspNameLabel,
                  onChanged: (text) =>
                      _onChanged(EnforcementField.ospName, text),
                ),
                IntakeTextField(
                  key: _keys.of(EnforcementField.ospAddress),
                  controller: _controllerOf(EnforcementField.ospAddress),
                  label: locale.intakeEnforcementOspAddressLabel,
                  keyboardType: TextInputType.streetAddress,
                  onChanged: (text) =>
                      _onChanged(EnforcementField.ospAddress, text),
                ),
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
                            textInputAction: TextInputAction.next,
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
                              key: _keys.of(EnforcementField.debtPeriodFrom),
                              controller: _controllerOf(
                                EnforcementField.debtPeriodFrom,
                              ),
                              label:
                                  locale.intakeEnforcementDebtPeriodFromLabel,
                              textInputAction: TextInputAction.next,
                              errorText: state
                                  .errorOf(EnforcementField.debtPeriodFrom)
                                  ?.textOf(locale),
                              onChanged: (text) => _onChanged(
                                EnforcementField.debtPeriodFrom,
                                text,
                              ),
                            ),
                          ),
                          const SizedBox(width: AlgLayout.twoUpGap),
                          Expanded(
                            child: DateField(
                              key: _keys.of(EnforcementField.debtPeriodTo),
                              controller: _controllerOf(
                                EnforcementField.debtPeriodTo,
                              ),
                              label: locale.intakeEnforcementDebtPeriodToLabel,
                              hint: form.isDebtPeriodToToday
                                  ? locale.intakeEnforcementDebtPeriodTodayHint
                                  : null,
                              enabled: !form.isDebtPeriodToToday,
                              textInputAction: TextInputAction.done,
                              errorText: state
                                  .errorOf(EnforcementField.debtPeriodTo)
                                  ?.textOf(locale),
                              onChanged: (text) => _onChanged(
                                EnforcementField.debtPeriodTo,
                                text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      _SwitchRow(
                        label: locale.intakeEnforcementDebtPeriodToToday,
                        value: form.isDebtPeriodToToday,
                        onChanged: (value) =>
                            _setPeriodToToday(isToToday: value),
                      ),
                    ],
                  ),
                ),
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
                    key: _keys.of(EnforcementField.calcDate),
                    title: locale.intakeEnforcementCalcDateQuestion,
                    child: DateField(
                      controller: _controllerOf(EnforcementField.calcDate),
                      label: locale.intakeEnforcementCalcDateLabel,
                      textInputAction: TextInputAction.done,
                      errorText: state
                          .errorOf(EnforcementField.calcDate)
                          ?.textOf(locale),
                      onChanged: (text) =>
                          _onChanged(EnforcementField.calcDate, text),
                    ),
                  ),
                if (form.showsCalcRequested)
                  FollowUpBlock(
                    title: locale.intakeEnforcementCalcRequestedQuestion,
                    child: IntakeChoiceChips<YesNoUnknown>(
                      options: yesNo,
                      selected: form.calcRequested,
                      onSelected: (answer) =>
                          add(EnforcementCalcRequestedChangedEvent(answer)),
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

/// Регион: название и код из `RuRegions`. Обязателен (D67), крестик
/// оставлен: сброшенный регион «Дальше» не пропустит, ошибка встанет у поля.
/// Неизвестный код (список поменялся) показывается как есть, без названия.
class _RegionField extends StatelessWidget {
  const _RegionField({
    required this.code,
    required this.onTap,
    required this.onClear,
  });

  final String? code;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final selected = code;
    final region = selected == null ? null : RuRegions.byCode(selected);

    return PickerField(
      label: locale.intakeEnforcementRegionLabel,
      icon: AlgIcons.map,
      hint: locale.intakeEnforcementRegionHint,
      value: region?.name ?? selected,
      caption: region?.code,
      onTap: onTap,
      onClear: onClear,
      clearLabel: locale.intakeEnforcementRegionClear,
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
