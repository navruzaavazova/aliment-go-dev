import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:ui_kit/ui_kit.dart';

/// О ДОЛЖНИКЕ — «Подача листа» при «не возбуждено», лист ещё не направляли
/// (SPEC AG-0048 §4): одно многострочное поле клиента «Что известно о работе
/// и имуществе» (К-34). Необязательное, до 500 символов — дальше ввод
/// стоит; поле растёт по тексту. Подзаголовок, подсказка и «Необязательно»
/// — наш текст (⏳ Q83).
///
/// **ПДн** (`debtor_profile.known_info`, `x-pii`): в модель не уходит,
/// в логи не пишется.
class KnownInfoSection extends StatelessWidget {
  const KnownInfoSection({required this.fields, super.key});

  /// Высота пустого поля — как у многострочных полей S9 (D65).
  static const double _minHeight = 96;

  final EnforcementFields fields;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionCaps(title: locale.intakeKnownInfoCaps),
        Column(
          key: fields.keyOf(EnforcementField.knownInfo),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FieldLabel(locale.intakeKnownInfoLabel),
            AppTextArea(
              controller: fields.controllerOf(EnforcementField.knownInfo),
              maxLength: EnforcementForm.knownInfoMaxLength,
              // Счётчик нейтральный, как на кадре `#d13-no` (412 / 500).
              warnBefore: null,
              minHeight: _minHeight,
              hint: locale.intakeKnownInfoHint,
              counterLabel: locale.intakeKnownInfoOptional,
              onChanged: (text) =>
                  fields.onChanged(EnforcementField.knownInfo, text),
            ),
          ],
        ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}
