import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/inputs/app_text_field.dart';

/// Поле даты: ввод `дд.мм.гггг` с цифровой клавиатуры, точки ставит маска.
///
/// Поле отдаёт сырой текст, а не дату: недописанное `12.0` и пустое поле —
/// разные вещи, и различает их проверка по «Дальше» (`DateInput.parse`
/// из `common_base`), а не поле. Проверки по потере фокуса нет (SPEC §4).
///
/// Календаря нет: макета выбора даты нет, а голый `showDatePicker` —
/// Material вне кита (design.md §8). Иконки календаря тоже нет, чтобы не
/// было кнопки, которая ничего не делает.
// TODO(AG-0010): календарь — когда появится макет (docs/followups.md).
class DateField extends StatelessWidget {
  const DateField({
    this.controller,
    this.focusNode,
    this.label,
    this.errorText,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    this.enabled = true,
    this.hint,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Подпись над полем. Без неё — когда подпись рисует обёртка
  /// (`UnknownAnswerField`).
  final String? label;

  /// Ошибка под полем; с ней поле красное.
  final String? errorText;

  /// Текст поля после маски — как есть, с точками.
  final ValueChanged<String>? onChanged;

  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// `false` — поле выключено: идёт запись того, что в нём введено,
  /// или значение задано иначе («По сегодня» на S4.4).
  final bool enabled;

  /// Подсказка вместо формата `дд.мм.гггг`: «Сегодня» у выключенного «По».
  final String? hint;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    focusNode: focusNode,
    label: label,
    hint: hint ?? context.locale.kitDateHint,
    state: !enabled
        ? FieldState.disabled
        : errorText == null
        ? FieldState.normal
        : FieldState.error,
    errorText: errorText,
    keyboardType: TextInputType.number,
    textInputAction: textInputAction,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    inputFormatters: const <TextInputFormatter>[DateMaskFormatter()],
  );
}

/// Маска `дд.мм.гггг`: остаются только цифры, не больше восьми, точки
/// встают перед третьей и пятой цифрой.
///
/// Точка ставится, когда за ней уже есть цифра (`123` → `12.3`), а не сразу
/// после второй: иначе стереть её было бы нельзя — маска возвращала бы
/// точку на каждое удаление. Курсор остаётся после той же цифры, что до
/// маски, — правка в середине не уводит его в конец.
class DateMaskFormatter extends TextInputFormatter {
  const DateMaskFormatter() : _maxDigits = 8, _dotsAfter = const <int>{2, 4};

  /// Маска месяца `мм.гггг` — период «месяц и год» на S7 (D74).
  const DateMaskFormatter.month() : _maxDigits = 6, _dotsAfter = const <int>{2};

  /// Лишние цифры (вставили дату со временем) отрезаются с конца.
  final int _maxDigits;

  /// После скольких цифр стоит точка.
  final Set<int> _dotsAfter;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue _,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final cursor = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, text.length)
        : text.length;

    final digits = _digitsOf(text);
    final kept = digits.length > _maxDigits
        ? digits.substring(0, _maxDigits)
        : digits;
    final digitsBeforeCursor = _digitsOf(text.substring(0, cursor)).length
        .clamp(0, kept.length);

    final buffer = StringBuffer();
    var offset = 0;
    for (var index = 0; index < kept.length; index++) {
      if (_dotsAfter.contains(index)) buffer.write('.');
      buffer.write(kept[index]);
      if (index + 1 == digitsBeforeCursor) offset = buffer.length;
    }
    final masked = buffer.toString();

    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  static final RegExp _nonDigits = RegExp(r'\D');

  static String _digitsOf(String text) => text.replaceAll(_nonDigits, '');
}
