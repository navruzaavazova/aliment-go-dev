// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonNoConnection =>
      'Нет соединения. Проверьте интернет и попробуйте снова';

  @override
  String get commonSomethingWentWrong =>
      'Что-то пошло не так. Попробуйте ещё раз';

  @override
  String get kitA11yBack => 'Назад';

  @override
  String get kitA11yClose => 'Закрыть';

  @override
  String get kitA11yOtpCode => 'Код подтверждения';

  @override
  String get kitA11yRemoveFilter => 'Убрать фильтр';

  @override
  String get kitA11yRuleMet => 'выполнено';

  @override
  String get kitA11yRuleNotMet => 'не выполнено';
}
