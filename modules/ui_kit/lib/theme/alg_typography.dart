import 'package:flutter/widgets.dart';

/// Текстовые стили кита: Manrope — заголовки и числа, Inter — текст
/// и элементы управления. Все размеры ≥ 12 без исключений.
///
/// Значения — из кита Olamiz 1:1 (D40); расхождения с `tokens.json` дизайнера
/// разбираются сверкой, а не правкой здесь.
///
/// Цвет в стилях не задан намеренно: он берётся из `context.alg` в месте
/// применения, иначе один и тот же стиль пришлось бы дублировать под каждую
/// роль текста. Размер и начертание снаружи не переопределяем — правило
/// «экран не задаёт шрифт напрямую» держит `tool/check_ui_kit.dart`.
///
/// У всех Manrope-стилей [_manropeFallback]: знак, которого нет в Manrope
/// (например, `ʻ` U+02BB), подставляет Inter — вместо квадрата-тофу.
abstract final class AlgTypography {
  static const String _package = 'ui_kit';
  static const String _manrope = 'Manrope';
  static const String _inter = 'Inter';
  static const List<String> _manropeFallback = <String>[_inter];

  // --- Manrope ---

  /// Заголовок состояния, крупный заголовок корневого экрана.
  static const TextStyle display = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.6,
  );

  /// Название документа, заголовок экрана без `ScreenHeader`.
  static const TextStyle h1 = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.21,
  );

  /// Заголовок `ScreenHeader` и блока внутри экрана.
  static const TextStyle h2 = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );

  /// Число метрики: `MetricStrip`, сводка плана.
  static const TextStyle metric = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 19,
    fontWeight: FontWeight.w700,
  );

  /// Выделенная строка: заголовок шага, вопроса, факта.
  static const TextStyle rowStrong = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  /// Цифра в ячейке OTP.
  static const TextStyle otpDigit = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 24,
    fontWeight: FontWeight.w700,
  );

  /// Заголовок пустого состояния — короткая строка над объяснением.
  static const TextStyle emptyTitle = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  /// Мелкое число или подпись в плотном чипе.
  static const TextStyle chipSm = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  /// Инициалы в круге.
  static const TextStyle avatarInitials = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  /// Цифра или инициалы в мелком круге — номер шага в круге 28.
  static const TextStyle avatarInitialsSm = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );

  // --- Inter ---

  /// Основная кнопка.
  static const TextStyle button = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  /// Кнопка среднего размера.
  static const TextStyle buttonSm = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  /// Текстовая кнопка без заливки.
  static const TextStyle buttonText = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w500,
  );

  /// Основной текст абзацем.
  static const TextStyle body = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.55,
  );

  /// Подпись к элементу управления, пункт чек-листа.
  static const TextStyle label = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  /// Заголовок строки списка.
  static const TextStyle rowTitle = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// Обычная строка списка.
  static const TextStyle row = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  /// Текст чипа и мелкой плашки.
  static const TextStyle chip = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  /// Текст неактивного чипа — тот же кегль, что у [chip], но легче:
  /// вес отличает выбранный фильтр от невыбранного.
  static const TextStyle chipMuted = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );

  /// Объяснение под заголовком пустого состояния.
  static const TextStyle emptyText = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.55,
  );

  /// Вторичный текст и подписи под заголовками.
  static const TextStyle secondary = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  /// Подсказка поля ввода и текст ошибки.
  static const TextStyle hint = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  /// Мелкая подпись: мета строки, подпись под метрикой.
  static const TextStyle caption = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );

  /// Капслок бейджей и заголовков групп.
  static const TextStyle caps = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.48,
  );

  /// Метка плотной кнопки: длинная подпись шестнадцатым на узком экране
  /// не помещается.
  static const TextStyle buttonDense = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  /// Строка формы — `SheetOptionRow`: без иконок и крупнее строк списка.
  static const TextStyle formRow = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w500,
  );

  /// Выбранная строка формы: кегль [formRow], вес выше — выбор читается
  /// весом и цветом.
  static const TextStyle formRowSelected = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  /// Текст в поле ввода и подсказка-плейсхолдер.
  ///
  /// 16px, а не 15 как `body`: в ките поля нарисованы шестнадцатым, и это
  /// не косметика — на iOS поле с текстом мельче 16 зумит экран при фокусе.
  static const TextStyle field = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w400,
  );

  /// Введённое значение в поле ввода — то же поле, но заполненное.
  static const TextStyle fieldFilled = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  /// Ссылка внутри текста.
  static const TextStyle link = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    decoration: TextDecoration.underline,
  );

  // --- Стартовый экран ---
  //
  // Два стиля вордмарка на S0 (AG-0006): общими не становятся и вне
  // стартового экрана не применяются. Из кита Olamiz 1:1 (его сплеш).
  //
  // Разряд в ките задан в `em`, а во Flutter [TextStyle.letterSpacing] — это
  // логические пиксели, и `textScaler` их **не** масштабирует. Здесь лежит
  // разряд для масштаба 1.0 ([splashTrackingEm] × размер); при системном
  // шрифте больше единицы экран пересчитывает его сам, иначе на глаз строка
  // сожмётся.

  /// Разряд обоих стилей вордмарка — `.16em` из кита.
  static const double splashTrackingEm = 0.16;

  /// Вордмарк «AlimentGo». Логотип, а не текст: не переносится.
  static const TextStyle splashWordmark = TextStyle(
    fontFamily: _manrope,
    fontFamilyFallback: _manropeFallback,
    package: _package,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    letterSpacing: splashTrackingEm * 34,
  );

  /// Подпись под вордмарком, одна строка капслоком.
  static const TextStyle splashCaption = TextStyle(
    fontFamily: _inter,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: splashTrackingEm * 12,
  );
}
