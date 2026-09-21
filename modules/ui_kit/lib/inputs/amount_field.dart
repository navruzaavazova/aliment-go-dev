import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/inputs/app_text_field.dart';

/// Поле суммы в целых рублях: цифровая клавиатура, разряды через пробел —
/// «320 000» (SPEC S4.4).
///
/// Поле отдаёт сырой текст: разбирает его проверка по «Дальше»
/// (`AmountInput.parse` из `common_base`). Вставку с нецифрами поле
/// не чистит — её поймает проверка с «Только цифры, без копеек», а не молчаливая
/// обрезка «15 000,50» до «1 500 050».
class AmountField extends StatelessWidget {
  const AmountField({
    this.controller,
    this.focusNode,
    this.label,
    this.errorText,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Подпись над полем: «Сумма, ₽», «Сумма в месяц, ₽».
  final String? label;

  /// Ошибка под полем; с ней поле красное.
  final String? errorText;

  /// Текст поля после группировки — с пробелами.
  final ValueChanged<String>? onChanged;

  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    focusNode: focusNode,
    label: label,
    state: errorText == null ? FieldState.normal : FieldState.error,
    errorText: errorText,
    keyboardType: TextInputType.number,
    textInputAction: textInputAction,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    inputFormatters: const <TextInputFormatter>[AmountGroupingFormatter()],
  );
}

/// Разряды через пробел, пока во вводе только цифры и пробелы.
///
/// Нецифры (вставка «15 000,50») текст не трогают: исправлять за человека
/// сумму нельзя, ошибку покажет проверка по «Дальше». Больше [maxDigits] цифр
/// не набирается — дальше число всё равно не влезло бы в `int`, и человек
/// получил бы ошибку про копейки, которых не вводил. Курсор остаётся после
/// той же цифры, что до группировки.
class AmountGroupingFormatter extends TextInputFormatter {
  const AmountGroupingFormatter();

  /// Сотни миллиардов рублей — с запасом для любого долга по алиментам.
  static const int maxDigits = 12;

  /// Те же разделители, что понимает `AmountInput.parse`.
  static final RegExp _separators = RegExp('[ \u00A0\u202F]');
  static final RegExp _digitsOnly = RegExp(r'^\d*$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final digits = text.replaceAll(_separators, '');
    if (!_digitsOnly.hasMatch(digits)) return newValue;
    if (digits.length > maxDigits) return oldValue;

    final cursor = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, text.length)
        : text.length;
    final digitsBeforeCursor = text
        .substring(0, cursor)
        .replaceAll(_separators, '')
        .length;

    final grouped = AmountInput.groupDigits(digits);

    return TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(
        offset: _offsetAfterDigits(grouped, digitsBeforeCursor),
      ),
    );
  }

  /// Позиция в [grouped] сразу после [count]-й цифры.
  static int _offsetAfterDigits(String grouped, int count) {
    if (count == 0) return 0;

    var seen = 0;
    for (var index = 0; index < grouped.length; index++) {
      if (grouped[index] != ' ') seen++;
      if (seen == count) return index + 1;
    }

    return grouped.length;
  }
}
