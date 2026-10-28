import 'package:common_base/src/localization/app_locale.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Форматирование дат и времени для показа пользователю.
///
/// Показываем в локальной зоне устройства (`toLocal()`), а не в фиксированной
/// (D37): в РФ 11 часовых поясов, и пользователь ждёт своё время, а не
/// московское. Пакет `timezone` не нужен — зону знает сама ОС.
///
/// Календарные даты (ISO-дата без времени: срок, дата решения суда) от этого
/// не страдают: `DateTime.parse('2026-09-04')` — локальная полночь, `toLocal()`
/// её не сдвигает.
///
/// Даты в ARB не форматируем: DateTime-плейсхолдер `intl` печатает время в зоне
/// самого `DateTime` — вышло бы два способа с разным результатом.
abstract final class AppDateFormat {
  static const String _datePattern = 'dd.MM.yyyy';
  static const String _timePattern = 'HH:mm';
  static const String _dateTimePattern = 'dd.MM.yyyy, HH:mm';
  static const String _dayMonthPattern = 'd MMMM';
  static const String _dayMonthShortPattern = 'd MMM';
  static const String _dayMonthYearPattern = 'd MMMM y';

  /// Подгружает символы дат для поддерживаемых локалей.
  ///
  /// Вызывается из composition root до `runApp`, а в тестах форматтера — до
  /// первого форматирования: без этого `DateFormat` с явной локалью падает
  /// на неинициализированных данных.
  static Future<void> ensureInitialized() async {
    for (final locale in AppLocale.supported) {
      await initializeDateFormatting(locale.languageCode);
    }
  }

  /// Дата: `04.09.2026`.
  static String date(DateTime dateTime, Locale locale) =>
      _format(dateTime, locale, _datePattern);

  /// Время: `18:30`.
  static String time(DateTime dateTime, Locale locale) =>
      _format(dateTime, locale, _timePattern);

  /// День и месяц словом: `12 октября` — срок в тексте и бейдже (S8).
  static String dayMonth(DateTime dateTime, Locale locale) =>
      _format(dateTime, locale, _dayMonthPattern);

  /// День и месяц сокращённо: `12 окт.` — число метрики (S8).
  static String dayMonthShort(DateTime dateTime, Locale locale) =>
      _format(dateTime, locale, _dayMonthShortPattern);

  /// День, месяц словом и год: `1 октября 2026` — «Аккаунт с …» на S11,
  /// редакция политики.
  static String dayMonthYear(DateTime dateTime, Locale locale) =>
      _format(dateTime, locale, _dayMonthYearPattern);

  /// Дата и время: `04.09.2026, 18:30`.
  static String dateTime(DateTime dateTime, Locale locale) =>
      _format(dateTime, locale, _dateTimePattern);

  static String _format(DateTime dateTime, Locale locale, String pattern) {
    // Неподдерживаемая локаль уводится на fallback: символов для неё
    // не инициализировано, DateFormat упал бы прямо в UI.
    final resolved = AppLocale.resolve(<Locale>[locale], AppLocale.supported);

    return DateFormat(
      pattern,
      resolved.languageCode,
    ).format(dateTime.toLocal());
  }
}
