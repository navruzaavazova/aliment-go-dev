import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/cards/follow_up_block.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/code_point_length_formatter.dart';
import 'package:ui_kit/inputs/value_text_field.dart';

/// Раскрытие вопроса спецблока в `QuestionCard` (AG-0037, D74, макет
/// AG-0035 П2, Д-144) — рядом с `QuestionYearPeriodField`. Как у периода
/// годами: значение — сырой ввод снаружи, проверку делает экран, сюда
/// приходит готовая ошибка; `onChanged` `null` — поле только показывает.
///
/// Свободный текст — «Другое (свободный текст)»: поле «Опишите своими
/// словами» до [maxLength] кодовых точек и подсказка «Без имён и адресов»
/// (правило 07 кита). **ПДн** — экран не пишет текст в логи.
class QuestionTextField extends StatelessWidget {
  const QuestionTextField({
    required this.value,
    required this.onChanged,
    required this.maxLength,
    this.errorText,
    super.key,
  });

  final String value;
  final ValueChanged<String>? onChanged;
  final int maxLength;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return FollowUpBlock(
      child: ValueTextField(
        value: value,
        onChanged: onChanged,
        label: locale.kitQuestionTextLabel,
        helperText: locale.kitQuestionTextHelper,
        errorText: errorText,
        state: errorText == null ? FieldState.normal : FieldState.error,
        textInputAction: TextInputAction.done,
        inputFormatters: <TextInputFormatter>[
          CodePointLengthFormatter(maxLength),
        ],
      ),
    );
  }
}
