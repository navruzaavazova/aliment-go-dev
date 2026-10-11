import 'package:flutter/widgets.dart';

/// Переходы выбора региона S4.4 (AG-0024). Реализация — в модуле навигации:
/// закрыть экран и вернуть код полю «Регион».
abstract interface class RegionPickerRouter {
  /// Выбран регион с кодом [code].
  void pick(BuildContext context, String code);

  /// «Назад» — выбор не менялся.
  void close(BuildContext context);
}
