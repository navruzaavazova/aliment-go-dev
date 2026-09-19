import 'package:common_base/src/localization/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Доступ к словарю из presentation-слоя: `context.locale.commonRetry`.
///
/// `AppLocalizations.of` в коде экранов не пишем — только через этот геттер.
extension LocalizationExtension on BuildContext {
  /// Словарь текущей локали.
  ///
  /// Требует `Localizations` в дереве, то есть контекст ниже `MaterialApp`.
  /// Выше него (экран несостоявшегося старта) строк из ARB нет и быть не может.
  AppLocalizations get locale => AppLocalizations.of(this);
}
