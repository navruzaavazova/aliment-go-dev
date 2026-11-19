import 'package:common_base/src/localization/app_locale.dart';
import 'package:common_base/src/localization/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Размер файла для показа пользователю — «1,2 МБ» (SPEC AG-0047 §4).
///
/// Всегда мегабайты с одним знаком после запятой, по 1024: справочный PDF
/// клиента — около мегабайта, своих подписей для байт и килобайт у макета
/// нет. Меньше 0,1 МБ — «0,1 МБ»: ноль показал бы пустой файл. Единица —
/// из словаря (`commonFileSizeMb`), число — по правилам локали.
abstract final class AppFileSize {
  static const int _bytesInMb = 1024 * 1024;
  static const double _minMb = 0.1;

  /// [bytes] → «1,2 МБ».
  static String format(int bytes, AppLocalizations strings, Locale locale) {
    final resolved = AppLocale.resolve(<Locale>[locale], AppLocale.supported);
    final megabytes = bytes / _bytesInMb;
    final number = NumberFormat(
      '0.0',
      resolved.languageCode,
    ).format(megabytes < _minMb ? _minMb : megabytes);

    return strings.commonFileSizeMb(number);
  }
}
