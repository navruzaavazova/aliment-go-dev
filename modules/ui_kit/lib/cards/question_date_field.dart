import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/cards/follow_up_block.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/date_field.dart';
import 'package:ui_kit/inputs/value_text_field.dart';

/// Раскрытие вопроса спецблока в `QuestionCard` (AG-0037, D74, макет
/// AG-0035 П2, Д-144) — рядом с `QuestionYearPeriodField`. Как у периода
/// годами: значение — сырой ввод снаружи, проверку делает экран, сюда
/// приходит готовая ошибка; `onChanged` `null` — поле только показывает.
///
/// Одна дата — «Да (укажите дату)»: [FollowUpBlock] с подписью [title]
/// (из банка, «Дата постановления»), поле `дд.мм.гггг`.
class QuestionDateField extends StatelessWidget {
  const QuestionDateField({
    required this.value,
    required this.onChanged,
    this.title,
    this.errorText,
    super.key,
  });

  /// Подпись раскрытия; `null` — «Дата».
  final String? title;

  final String value;
  final ValueChanged<String>? onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return FollowUpBlock(
      title: title ?? locale.kitQuestionDate,
      child: ValueTextField(
        value: value,
        onChanged: onChanged,
        label: locale.kitQuestionDate,
        hint: locale.kitDateHint,
        errorText: errorText,
        state: errorText == null ? FieldState.normal : FieldState.error,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: const <TextInputFormatter>[DateMaskFormatter()],
      ),
    );
  }
}
