import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/cards/follow_up_block.dart';
import 'package:ui_kit/cards/question_card.dart';
import 'package:ui_kit/controls/app_switch.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/value_text_field.dart';
import 'package:ui_kit/theme/alg_layout.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Период годами «2022–2024» — раскрытие под «Да» в `QuestionCard`
/// (больничные и вычеты, D66): [FollowUpBlock] «Период», два поля
/// «С года» · «По год», по четыре цифры, и «По сегодня» (D67).
///
/// Значения — сырой ввод снаружи: недописанный год тоже значение, его
/// хранит черновик. Проверку делает экран, сюда приходит [errorText] —
/// оба поля в ошибке, строка под ними. «По сегодня» включено — «По год»
/// выключено и пусто, с подсказкой «Сегодня», как период долга на S4.4.
class QuestionYearPeriodField extends StatelessWidget {
  const QuestionYearPeriodField({
    required this.from,
    required this.to,
    required this.onFromChanged,
    required this.onToChanged,
    this.isToToday = false,
    this.onToTodayChanged,
    this.errorText,
    super.key,
  });

  static const double _gap = 10;

  /// «С года» как введено.
  final String from;

  /// «По год» как введено; при [isToToday] не показывается.
  final String to;

  /// `null` — поля показывают значение, но не меняют его.
  final ValueChanged<String>? onFromChanged;
  final ValueChanged<String>? onToChanged;

  /// «По сегодня» включено.
  final bool isToToday;

  /// `null` — переключатель показывает значение, но не меняет его.
  final ValueChanged<bool>? onToTodayChanged;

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
                  action: isToToday
                      ? TextInputAction.done
                      : TextInputAction.next,
                  isError: isError,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: isToToday
                    ? _YearField(
                        label: locale.kitQuestionYearTo,
                        value: '',
                        hint: locale.kitQuestionYearToday,
                        onChanged: null,
                        action: TextInputAction.done,
                        isError: false,
                        isEnabled: false,
                      )
                    : _YearField(
                        label: locale.kitQuestionYearTo,
                        value: to,
                        onChanged: onToChanged,
                        action: TextInputAction.done,
                        isError: isError,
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

/// Поле года: цифры, не больше четырёх.
class _YearField extends StatelessWidget {
  const _YearField({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.action,
    required this.isError,
    this.hint,
    this.isEnabled = true,
  });

  static const int _yearLength = 4;

  final String label;
  final String value;
  final ValueChanged<String>? onChanged;
  final TextInputAction action;
  final bool isError;

  /// Подсказка вместо «ГГГГ» — «Сегодня» у выключенного «По год».
  final String? hint;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) => ValueTextField(
    value: value,
    onChanged: onChanged,
    label: label,
    hint: hint ?? context.locale.kitQuestionYearHint,
    state: !isEnabled
        ? FieldState.disabled
        : isError
        ? FieldState.error
        : FieldState.normal,
    keyboardType: TextInputType.number,
    textInputAction: action,
    inputFormatters: <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(_yearLength),
    ],
  );
}

/// «По сегодня»: подпись слева, `AppSwitch` справа, нажимается вся строка
/// высотой не меньше [AlgShapes.minTouch] — как на S4.4. Общая у периодов
/// годами и «месяц и год» (D74).
class QuestionToTodayRow extends StatelessWidget {
  const QuestionToTodayRow({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;

    return MergeSemantics(
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AlgTypography.row.copyWith(
                    color: context.alg.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AlgLayout.twoUpGap),
              AppSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
