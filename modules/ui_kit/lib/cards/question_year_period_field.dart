import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/cards/follow_up_block.dart';
import 'package:ui_kit/cards/question_card.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/value_text_field.dart';

/// Период годами «2022–2024» — раскрытие под «Да» в `QuestionCard`
/// (больничные и вычеты, D66): [FollowUpBlock] «Период» и два поля
/// «С года» · «По год», по четыре цифры.
///
/// Значения — сырой ввод снаружи: недописанный год тоже значение, его
/// хранит черновик. Проверку делает экран, сюда приходит [errorText] —
/// оба поля в ошибке, строка под ними.
class QuestionYearPeriodField extends StatelessWidget {
  const QuestionYearPeriodField({
    required this.from,
    required this.to,
    required this.onFromChanged,
    required this.onToChanged,
    this.errorText,
    super.key,
  });

  static const double _gap = 10;

  /// «С года» как введено.
  final String from;

  /// «По год» как введено.
  final String to;

  /// `null` — поля показывают значение, но не меняют его.
  final ValueChanged<String>? onFromChanged;
  final ValueChanged<String>? onToChanged;

  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final error = errorText;
    final isError = error != null;

    return FollowUpBlock(
      title: locale.kitQuestionPeriod,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _YearField(
                  label: locale.kitQuestionYearFrom,
                  value: from,
                  onChanged: onFromChanged,
                  action: TextInputAction.next,
                  isError: isError,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: _YearField(
                  label: locale.kitQuestionYearTo,
                  value: to,
                  onChanged: onToChanged,
                  action: TextInputAction.done,
                  isError: isError,
                ),
              ),
            ],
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

/// Поле года: цифры, не больше четырёх.
class _YearField extends StatelessWidget {
  const _YearField({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.action,
    required this.isError,
  });

  static const int _yearLength = 4;

  final String label;
  final String value;
  final ValueChanged<String>? onChanged;
  final TextInputAction action;
  final bool isError;

  @override
  Widget build(BuildContext context) => ValueTextField(
    value: value,
    onChanged: onChanged,
    label: label,
    hint: context.locale.kitQuestionYearHint,
    state: isError ? FieldState.error : FieldState.normal,
    keyboardType: TextInputType.number,
    textInputAction: action,
    inputFormatters: <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(_yearLength),
    ],
  );
}
