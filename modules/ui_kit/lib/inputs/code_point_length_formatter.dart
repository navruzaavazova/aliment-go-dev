import 'package:flutter/services.dart';

/// Предел длины ввода в кодовых точках Unicode — так `maxLength` считает
/// JSON Schema контракта и бэкенд (AG-0026). `LengthLimitingTextInputFormatter`
/// считает графемы: эмодзи из нескольких кодовых точек прошёл бы ввод
/// и упал бы на проверке.
///
/// Набрать и вставить сверх [maxLength] нельзя; вставка обрезается по пределу.
/// Текст, поставленный в контроллер программно, может оказаться длиннее —
/// тогда поле его не режет (обрезка молча съела бы чужой текст): стирать
/// можно, дописывать — нет.
class CodePointLengthFormatter extends TextInputFormatter {
  const CodePointLengthFormatter(this.maxLength);

  final int maxLength;

  /// Длина [text] так, как её считают контракт и бэкенд, — кодовые точки.
  static int lengthOf(String text) => text.runes.length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newLength = lengthOf(newValue.text);
    final oldLength = lengthOf(oldValue.text);

    if (newLength <= maxLength || newLength <= oldLength) return newValue;
    if (oldLength >= maxLength) return oldValue;

    final truncated = String.fromCharCodes(newValue.text.runes.take(maxLength));
    final offset = newValue.selection.baseOffset.clamp(0, truncated.length);

    return TextEditingValue(
      text: truncated,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
