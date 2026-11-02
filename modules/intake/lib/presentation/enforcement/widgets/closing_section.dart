import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:ui_kit/ui_kit.dart';

/// Вопросы окончания на S4.4 при «окончено» (D73): основание окончания,
/// утеря листа и постановление об окончании на руках. Формулировки —
/// вкладка «Окончено» документа клиента от 30.10.2026; вопрос «Осталась ли
/// задолженность?» не задаём — сумма долга и так обязательна.
///
/// Основание — радио-строками, а не чипами: вариант «Исполнительные
/// документы направлены для удержания на работу должника» в однострочный
/// чип не помещается и обрезался бы.
class ClosingSection extends StatelessWidget {
  const ClosingSection({required this.fields, super.key});

  /// Промежуток между радио-строками — как между чипами.
  static const double _rowGap = 8;

  final EnforcementFields fields;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = fields.form;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IntakeQuestion(
          title: locale.intakeClosedReasonQuestion,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _rowGap,
            children: <Widget>[
              for (final (reason, label) in <(ClosedReason, String)>[
                (
                  ClosedReason.actualExecution,
                  locale.intakeClosedReasonActualExecution,
                ),
                (
                  ClosedReason.sentToEmployer,
                  locale.intakeClosedReasonSentToEmployer,
                ),
                (ClosedReason.impossible, locale.intakeClosedReasonImpossible),
                (ClosedReason.unknown, locale.intakeAnswerUnknown),
              ])
                SheetOptionRow(
                  label: label,
                  selected: form.closedReason == reason,
                  onTap: () =>
                      fields.add(EnforcementClosedReasonChangedEvent(reason)),
                ),
            ],
          ),
        ),
        IntakeQuestion(
          title: locale.intakeWritLostQuestion,
          child: IntakeChoiceChips<WritLost>(
            options: <(WritLost, String)>[
              (WritLost.bailiffs, locale.intakeWritLostBailiffs),
              (WritLost.creditor, locale.intakeWritLostCreditor),
              (WritLost.no, locale.intakeAnswerNo),
            ],
            selected: form.writLost,
            onSelected: (answer) =>
                fields.add(EnforcementWritLostChangedEvent(answer)),
          ),
        ),
        IntakeQuestion(
          title: locale.intakeClosingOrderQuestion,
          child: IntakeChoiceChips<YesNoUnknown>(
            options: <(YesNoUnknown, String)>[
              (YesNoUnknown.yes, locale.intakeAnswerYes),
              (YesNoUnknown.no, locale.intakeAnswerNo),
              (YesNoUnknown.unknown, locale.intakeAnswerUnknown),
            ],
            selected: form.closingOrderOnHand,
            onSelected: (answer) =>
                fields.add(EnforcementClosingOrderChangedEvent(answer)),
          ),
        ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}
