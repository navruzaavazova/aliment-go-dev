import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:ui_kit/ui_kit.dart';

/// «Подача листа» при «не возбуждено» и направленном листе (SPEC AG-0048
/// §3, D84): способ и дата получения листа ОСП — оба обязательны, от даты
/// срок возбуждения (`Deadline.from: writ_received`). Вопрос «направляли
/// ли лист» — на шаге 1. Формулировки — вкладка «Не возбуждено» документа
/// клиента от 30.10.2026.
class WritDeliverySection extends StatelessWidget {
  const WritDeliverySection({required this.fields, super.key});

  final EnforcementFields fields;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = fields.form;
    final channelError = fields.state.errorOf(EnforcementField.writChannel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IntakeQuestion(
          key: fields.keyOf(EnforcementField.writChannel),
          title: locale.intakeWritChannelQuestion,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              IntakeChoiceChips<SubmissionChannel>(
                options: <(SubmissionChannel, String)>[
                  (
                    SubmissionChannel.inPerson,
                    locale.intakeWritChannelInPerson,
                  ),
                  (SubmissionChannel.post, locale.intakeWritChannelPost),
                ],
                selected: form.writChannel,
                onSelected: (channel) =>
                    fields.add(EnforcementWritChannelChangedEvent(channel)),
              ),
              if (channelError != null) IntakeBlockError(channelError),
            ],
          ),
        ),
        IntakeQuestion(
          key: fields.keyOf(EnforcementField.writReceivedAt),
          title: locale.intakeWritReceivedAtQuestion,
          child: DateField(
            controller: fields.controllerOf(EnforcementField.writReceivedAt),
            label: locale.intakeWritReceivedAtLabel,
            textInputAction: TextInputAction.done,
            errorText: fields.errorTextOf(
              EnforcementField.writReceivedAt,
              locale,
            ),
            onChanged: (text) =>
                fields.onChanged(EnforcementField.writReceivedAt, text),
          ),
        ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}
