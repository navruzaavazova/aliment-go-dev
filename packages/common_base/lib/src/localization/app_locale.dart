import 'package:collection/collection.dart';
import 'package:common_base/src/localization/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Локали приложения и разрешение локали устройства.
///
/// Резолв — чистая функция, а не неявный дефолт Flutter: так поведение
/// на непредсказуемом списке локалей устройства зафиксировано и тестируется
/// без виджетов. Подпись совпадает с `localeListResolutionCallback`
/// у `MaterialApp` — передаётся туда напрямую.
abstract final class AppLocale {
  /// Язык по умолчанию: документация и макеты ревьюятся на ru,
  /// на него же уводим любую неподдерживаемую локаль устройства.
  static const Locale fallback = Locale('ru');

  /// Поддерживаемые локали — ровно те, для которых есть словарь.
  ///
  /// Список не дублируем: появится второй ARB — `ensureInitialized`,
  /// резолв и `MaterialApp` подхватят его вместе с генерацией.
  static const List<Locale> supported = AppLocalizations.supportedLocales;

  /// Первая локаль устройства, чей язык поддержан; иначе [fallback].
  ///
  /// Сравнение только по `languageCode`: `ru_RU` и `ru_KZ` — один и тот же
  /// словарь, страна и письменность на выбор строк не влияют.
  static Locale resolve(
    List<Locale>? deviceLocales,
    Iterable<Locale> supportedLocales,
  ) {
    for (final deviceLocale in deviceLocales ?? const <Locale>[]) {
      final match = supportedLocales.firstWhereOrNull(
        (locale) => locale.languageCode == deviceLocale.languageCode,
      );

      if (match != null) {
        return match;
      }
    }

    return fallback;
  }
}
