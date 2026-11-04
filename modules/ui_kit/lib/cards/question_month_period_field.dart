import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/cards/follow_up_block.dart';
import 'package:ui_kit/cards/question_card.dart';
import 'package:ui_kit/cards/question_year_period_field.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/date_field.dart';
import 'package:ui_kit/inputs/value_text_field.dart';

/// Раскрытие вопроса спецблока в `QuestionCard` (AG-0037, D74, макет
/// AG-0035 П2, Д-144) — рядом с `QuestionYearPeriodField`. Как у периода
/// годами: значение — сырой ввод снаружи, проверку делает экран, сюда
/// приходит готовая ошибка; `onChanged` `null` — поле только показывает.
///
/// Период «месяц и год» — неустойка считается помесячно (Д-144):
/// [FollowUpBlock] «Период», «С месяца» · «По месяц» `мм.гггг`
/// и «По сегодня». Включено «По сегодня» — «По месяц» выключено и пусто,
/// с подсказкой «Сегодня», как у периода годами (D67).
///
/// Ошибка — [errorText] под полями; красным — поле, в котором она:
/// [isFromError] («будущий месяц») и [isToError] («раньше начала»).
class QuestionMonthPeriodField extends StatelessWidget {
  const QuestionMonthPeriodField({
    required this.from,
    required this.to,
    required this.onFromChanged,
    required this.onToChanged,
    this.title,
    this.isToToday = false,
    this.onToTodayChanged,
    this.errorText,
    this.isFromError = false,
    this.isToError = false,
    super.key,
  });

  static const double _gap = 10;

  /// Подпись раскрытия из банка; `null` — «Период».
  final String? title;

  final String from;
  final String to;
  final ValueChanged<String>? onFromChanged;
  final ValueChanged<String>? onToChanged;
  final bool isToToday;
  final ValueChanged<bool>? onToTodayChanged;
  final String? errorText;
  final bool isFromError;
  final bool isToError;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final error = errorText;

    return FollowUpBlock(
      title: title ?? locale.kitQuestionPeriod,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _MonthField(
                  label: locale.kitQuestionMonthFrom,
                  value: from,
                  onChanged: onFromChanged,
                  action: isToToday
                      ? TextInputAction.done
                      : TextInputAction.next,
                  state: isFromError ? FieldState.error : FieldState.normal,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: isToToday
                    ? _MonthField(
                        label: locale.kitQuestionMonthTo,
                        value: '',
                        hint: locale.kitQuestionYearToday,
                        onChanged: null,
                        action: TextInputAction.done,
                        state: FieldState.disabled,
                      )
                    : _MonthField(
                        label: locale.kitQuestionMonthTo,
                        value: to,
                        onChanged: onToChanged,
                        action: TextInputAction.done,
                        state: isToError ? FieldState.error : FieldState.normal,
                      ),
              ),
            ],
          ),
          QuestionToTodayRow(
            label: locale.kitQuestionYearToToday,
            value: isToToday,
            onChanged: onToTodayChanged,
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: _gap),
            QuestionErrorText(error),
          ],
        ],
      ),
    );
  }
}

/// Поле месяца: цифры с маской `мм.гггг`.
class _MonthField extends StatelessWidget {
  const _MonthField({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.action,
    required this.state,
    this.hint,
  });

  final String label;
  final String value;
  final ValueChanged<String>? onChanged;
  final TextInputAction action;
  final FieldState state;
  final String? hint;

  @override
  Widget build(BuildContext context) => ValueTextField(
    value: value,
    onChanged: onChanged,
    label: label,
    hint: hint ?? context.locale.kitQuestionMonthHint,
    state: state,
    keyboardType: TextInputType.number,
    textInputAction: action,
    inputFormatters: const <TextInputFormatter>[DateMaskFormatter.month()],
  );
}
