import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:ui_kit/ui_kit.dart';

/// Производство на S4.4 — при «возбуждено» и «окончено»: номер и дата
/// возбуждения, дата окончания (только «окончено»), пристав, начальник
/// с «Не знаю» и «Проверяли на сайте ФССП?» со ссылкой на базу.
///
/// Начальник ОСП с «Не знаю» стоит своей строкой, а не парой с приставом,
/// как в макете: рядом со ссылкой поле из пары не помещается на 360
/// (⏳ дизайнеру на сверку). «Проверить в базе ФССП» открывает банк данных
/// исполнительных производств — адрес из инструкции клиента (AG-0025).
class ProceedingSection extends StatelessWidget {
  const ProceedingSection({
    required this.fields,
    required this.links,
    super.key,
  });

  final EnforcementFields fields;
  final IntakeLinks links;

  void _setOspHeadUnknown({required bool isUnknown}) {
    if (isUnknown) fields.clear(EnforcementField.ospHeadName);
    fields.add(EnforcementOspHeadUnknownChangedEvent(isUnknown: isUnknown));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = fields.form;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: AlgLayout.numberFieldFlex,
              child: IntakeTextField(
                key: fields.keyOf(EnforcementField.number),
                controller: fields.controllerOf(EnforcementField.number),
                label: locale.intakeEnforcementNumberLabel,
                onChanged: (text) =>
                    fields.onChanged(EnforcementField.number, text),
              ),
            ),
            const SizedBox(width: AlgLayout.twoUpGap),
            Expanded(
              flex: AlgLayout.dateFieldFlex,
              child: DateField(
                key: fields.keyOf(EnforcementField.openedAt),
                controller: fields.controllerOf(EnforcementField.openedAt),
                label: locale.intakeEnforcementOpenedAtLabel,
                textInputAction: TextInputAction.next,
                errorText: fields.errorTextOf(
                  EnforcementField.openedAt,
                  locale,
                ),
                onChanged: (text) =>
                    fields.onChanged(EnforcementField.openedAt, text),
              ),
            ),
          ],
        ),
        if (form.showsClosedAt)
          DateField(
            key: fields.keyOf(EnforcementField.closedAt),
            controller: fields.controllerOf(EnforcementField.closedAt),
            label: locale.intakeEnforcementClosedAtLabel,
            textInputAction: TextInputAction.next,
            errorText: fields.errorTextOf(EnforcementField.closedAt, locale),
            onChanged: (text) =>
                fields.onChanged(EnforcementField.closedAt, text),
          ),
        IntakeTextField(
          key: fields.keyOf(EnforcementField.bailiffName),
          controller: fields.controllerOf(EnforcementField.bailiffName),
          label: locale.intakeEnforcementBailiffLabel,
          keyboardType: TextInputType.name,
          onChanged: (text) =>
              fields.onChanged(EnforcementField.bailiffName, text),
        ),
        UnknownAnswerField(
          key: fields.keyOf(EnforcementField.ospHeadName),
          label: locale.intakeEnforcementOspHeadLabel,
          isUnknown: form.isOspHeadNameUnknown,
          onUnknownTap: () => _setOspHeadUnknown(isUnknown: true),
          onEnterTap: () => _setOspHeadUnknown(isUnknown: false),
          field: IntakeTextField(
            controller: fields.controllerOf(EnforcementField.ospHeadName),
            keyboardType: TextInputType.name,
            onChanged: (text) =>
                fields.onChanged(EnforcementField.ospHeadName, text),
          ),
        ),
        IntakeQuestion(
          title: locale.intakeEnforcementFsspQuestion,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              IntakeChoiceChips<YesNoUnknown>(
                // «Не знаю» у этого вопроса клиент не предлагает.
                options: <(YesNoUnknown, String)>[
                  (YesNoUnknown.yes, locale.intakeAnswerYes),
                  (YesNoUnknown.no, locale.intakeAnswerNo),
                ],
                selected: form.inFsspDatabase,
                onSelected: (answer) =>
                    fields.add(EnforcementFsspCheckedChangedEvent(answer)),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextLink(
                  label: locale.intakeEnforcementFsspLink,
                  icon: AlgIcons.openInNew,
                  textAlign: TextAlign.start,
                  onTap: () => unawaited(links.openFsspDatabase()),
                ),
              ),
            ],
          ),
        ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}
