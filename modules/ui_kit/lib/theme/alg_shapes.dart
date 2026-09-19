/// Геометрия кита: радиусы, отступы, тач-зоны и размеры иконок.
///
/// Числа отсюда, а не из головы: скруглений в ките ровно четыре, отступ экрана
/// один, минимальная тач-зона одна. Отдельного токена «spacing» нет намеренно —
/// кит задаёт конкретные отступы в конкретных компонентах, а не шкалу.
abstract final class AlgShapes {
  /// Карточки и крупные плашки.
  static const double radiusCard = 20;

  /// Нижний шит.
  static const double radiusSheet = 26;

  /// Поля ввода и кнопки.
  static const double radiusField = 16;

  /// Плитка категории и баннер внутри сетки.
  static const double radiusTile = 18;

  /// Пилюли: чипы, бейджи, круглые кнопки.
  static const double radiusPill = 100;

  /// Прямоугольный бейдж срока — `WaitBadge` (в olamiz — `StatusBadge`).
  static const double radiusBadge = 6;

  /// Горизонтальный отступ содержимого экрана.
  static const double screenPadding = 20;

  /// Промежуток в сетке карточек.
  static const double gridGap = 12;

  /// Внутренний отступ плитки — SpecTile, MetricTile.
  static const double tile = 16;

  /// Радиус размытия стеклянного слоя L1.
  static const double blur = 20;

  /// Минимальная зона нажатия: строки списка, звёзды, иконки-кнопки.
  static const double minTouch = 48;

  /// Иконка в плотной строке.
  static const double iconXs = 18;

  /// Иконка по умолчанию.
  static const double iconSm = 20;

  /// Иконка в кнопке и заголовке.
  static const double iconMd = 22;

  /// Крупная иконка: пустые состояния, круглые кнопки.
  static const double iconLg = 26;
}
