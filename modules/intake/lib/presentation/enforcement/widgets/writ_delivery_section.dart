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
import 'package:ui_kit/ui_kit.dart';

/// «Подача листа» на S4.4 при «не возбуждено» (D73): направляли ли лист
/// в ОСП; «да» — способ и дата получения листа ОСП, от неё срок
/// возбуждения (`Deadline.from: writ_received`); «нет» — подсказка, где
/// найти ОСП. Формулировки — вкладка «Не возбуждено» документа клиента
/// от 30.10.2026.
class WritDeliverySection extends StatelessWidget {
  const WritDeliverySection({
    required this.fields,
    required this.links,
    super.key,
  });

  final EnforcementFields fields;
  final IntakeLinks links;

  /// «Нет» стирает дату получения и в форме, и в поле.
  void _setWritSent({required bool isSent}) {
    if (!isSent) fields.clear(EnforcementField.writReceivedAt);
    fields.add(EnforcementWritSentChangedEvent(isSent: isSent));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = fields.form;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IntakeQuestion(
          title: locale.intakeWritSentQuestion,
          child: IntakeChoiceChips<bool>(
            options: <(bool, String)>[
              (true, locale.intakeWritSentYes),
              (false, locale.intakeWritSentNo),
            ],
            selected: form.writSent,
            onSelected: (isSent) => _setWritSent(isSent: isSent),
          ),
        ),
        if (form.showsWritReceipt) ...<Widget>[
          FollowUpBlock(
            title: locale.intakeWritChannelQuestion,
            child: IntakeChoiceChips<SubmissionChannel>(
              options: <(SubmissionChannel, String)>[
                (SubmissionChannel.inPerson, locale.intakeWritChannelInPerson),
                (SubmissionChannel.post, locale.intakeWritChannelPost),
              ],
              selected: form.writChannel,
              onSelected: (channel) =>
                  fields.add(EnforcementWritChannelChangedEvent(channel)),
            ),
          ),
          FollowUpBlock(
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
        ],
        if (form.showsOspSearch)
          InfoBanner(
            icon: AlgIcons.info,
            text: locale.intakeWritFindOsp,
            actionLabel: locale.intakeWritFindOspAction,
            onAction: () => unawaited(links.openOspSearch()),
          ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}
