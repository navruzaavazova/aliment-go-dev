import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Шаг-отметка в `StepCard` (AG-0054, SPEC §1, §8): ответы пользователя
/// и кнопка, которая открывает вопросы отметки.
///
/// Три вида:
/// - ответов нет — только кнопка [label] («Отметить»);
/// - ответы есть — панель [caption] («Вы отметили») со строками «вопрос —
///   ответ» и кнопка под ней («Изменить отметку»);
/// - без [onTap] (только чтение, D70) — панель без кнопки.
///
/// Ни ответов, ни [onTap] — не рисуется: фича слот не передаёт.
class StepMark extends StatelessWidget {
  const StepMark({
    required this.answers,
    required this.label,
    required this.icon,
    required this.caption,
    this.onTap,
    super.key,
  });

  static const EdgeInsets _panelPadding = EdgeInsets.fromLTRB(12, 10, 12, 4);
  static const double _panelRadius = 14;
  static const double _captionGap = 2;
  static const EdgeInsets _rowPadding = EdgeInsets.only(top: 6, bottom: 7);
  static const double _answerGap = 2;
  static const double _buttonGap = 12;

  final List<StepMarkAnswer> answers;

  /// Подпись кнопки: «Отметить» или «Изменить отметку».
  final String label;

  /// Иконка перед подписью: `fact_check` или `edit`.
  final IconData icon;

  /// Подпись панели в sentence case — капс поднимает виджет.
  final String caption;

  /// Без него кнопки нет — только чтение.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;
    if (answers.isEmpty && tap == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (answers.isNotEmpty)
          _AnswersPanel(caption: caption, answers: answers),
        if (answers.isNotEmpty && tap != null)
          const SizedBox(height: _buttonGap),
        if (tap != null)
          AppButton(
            label: label,
            onTap: tap,
            variant: ButtonVariant.secondary,
            size: ButtonSize.sm46,
            leading: icon,
          ),
      ],
    );
  }
}

class _AnswersPanel extends StatelessWidget {
  const _AnswersPanel({required this.caption, required this.answers});

  final String caption;
  final List<StepMarkAnswer> answers;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.neutralTintFill,
        borderRadius: BorderRadius.circular(StepMark._panelRadius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: StepMark._panelPadding,
        // Строки во всю ширину панели — волосяная линия между ними тоже.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              label: caption,
              excludeSemantics: true,
              child: Text(
                caption.toUpperCase(),
                style: AlgTypography.caps.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
            const SizedBox(height: StepMark._captionGap),
            for (final (index, answer) in answers.indexed)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: index == 0
                      ? null
                      : Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: Semantics(
                  label: '${answer.question}: ${answer.answer}',
                  excludeSemantics: true,
                  child: Padding(
                    padding: StepMark._rowPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          answer.question,
                          style: AlgTypography.caption.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: StepMark._answerGap),
                        Text(
                          answer.answer,
                          style: AlgTypography.rowTitle.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ответ на шаге-отметке: вопрос банка и ответ строкой — подпись варианта
/// или «{подпись даты}: {дата}». Строки собирает фича.
@immutable
class StepMarkAnswer {
  const StepMarkAnswer({required this.question, required this.answer});

  final String question;
  final String answer;
}
