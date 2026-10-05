/// Пределы текста ситуации на S5 (SPEC модуля 04 §3, D49).
///
/// Длина — в кодовых точках Unicode, как `maxLength` в JSON Schema контракта
/// и как её считает `AppTextArea`.
abstract final class SituationLimits {
  /// Меньше — кнопка «Разобрать ситуацию» выключена. Считается без пробелов
  /// по краям: сорок пробелов — не описание.
  static const int minLength = 40;

  /// Жёсткий предел поля. `message` может быть длиннее на строки чипсов —
  /// до 2200 в схеме (D49).
  static const int maxLength = 2000;

  static int lengthOf(String text) => text.runes.length;

  /// Хватает ли текста на разбор.
  static bool isLongEnough(String text) => lengthOf(text.trim()) >= minLength;

  /// Текст в пределе поля. Сверх — только если его подставили на входе
  /// (прошлый текст, строка «Неверно», D58): тогда человек сокращает сам.
  static bool fitsField(String text) => lengthOf(text) <= maxLength;
}
