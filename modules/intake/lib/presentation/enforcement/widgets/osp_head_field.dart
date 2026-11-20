import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:ui_kit/ui_kit.dart';

/// «Начальник ОСП» с «Не знаю» — в производстве («возбуждено»,
/// «окончено») и в секции отдела «Подачи листа», когда лист ещё
/// не направляли (SPEC AG-0048 §4). Имя нужно только шапке жалобы
/// и заявления; «Не знаю» стирает введённое.
class OspHeadField extends StatelessWidget {
  const OspHeadField({required this.fields, super.key});

  final EnforcementFields fields;

  void _setUnknown({required bool isUnknown}) {
    if (isUnknown) fields.clear(EnforcementField.ospHeadName);
    fields.add(EnforcementOspHeadUnknownChangedEvent(isUnknown: isUnknown));
  }

  @override
  Widget build(BuildContext context) => UnknownAnswerField(
    key: fields.keyOf(EnforcementField.ospHeadName),
    label: context.locale.intakeEnforcementOspHeadLabel,
    isUnknown: fields.form.isOspHeadNameUnknown,
    onUnknownTap: () => _setUnknown(isUnknown: true),
    onEnterTap: () => _setUnknown(isUnknown: false),
    field: IntakeTextField(
      controller: fields.controllerOf(EnforcementField.ospHeadName),
      keyboardType: TextInputType.name,
      onChanged: (text) => fields.onChanged(EnforcementField.ospHeadName, text),
    ),
  );
}
