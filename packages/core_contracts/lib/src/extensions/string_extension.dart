extension StringExtension on String {
  /// Строка к парсингу числа: запятая → точка, пробелы долой.
  String prepareForNum() => replaceAll(',', '.').replaceAll(RegExp(r'\s+'), '');

  /// Первая буква заглавная, остальные строчные.
  String capitalize() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1).toLowerCase()}';

  String replaceDotsAsComma() => replaceAll('.', ',');

  /// Убирает все пробельные символы, включая неразрывный пробел.
  String removeAllWhiteSpaces() => replaceAll(RegExp(r'\s'), '');

  String removeLast() => isEmpty ? this : substring(0, length - 1);

  String reverse() => split('').reversed.join();
}

extension StringOptionalExtension on String? {
  bool get isNullOrEmpty => this?.isEmpty ?? true;
}
